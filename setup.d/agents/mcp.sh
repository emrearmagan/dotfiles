#!/usr/bin/env bash

# Sync config/agents/mcp.json to every agent.
#   pi:     ~/.pi/agent/mcp.json (symlink, see dotfiles.sh)
#   maki:   config/maki/mcp.toml
#   cursor: ~/.cursor/mcp.json
#   claude: ~/.claude.json (via claude mcp add-json)
#   codex:  ~/.codex/config.toml
# pi reads mcp.json directly. The others each want their own format, so they get generated configs.
#
# Runs as part of ./setup --tag agents.
#
# Keep mcp.json portable: reference secrets as "${VAR}" ("Bearer ${VAR}" for Authorization).
# pi's "!cmd" values only work in pi.

MCP_SOURCE="$REPO_ROOT/config/agents/mcp.json"
# Names synced last run, so servers deleted from mcp.json get removed from Claude and Codex too.
MCP_STATE="${XDG_STATE_HOME:-$HOME/.local/state}/mcp-sync/servers"

MCP_JQ='
def tkey: if test("^[A-Za-z0-9_-]+$") then . else tojson end;
def tval:
	if type == "array" then "[" + (map(tojson) | join(", ")) + "]"
	elif type == "object" then "{ " + (to_entries | map("\(.key | tkey) = \(.value | tojson)") | join(", ")) + " }"
	else tojson end;
def envref: (capture("^\\$\\{(?<v>[A-Za-z_][A-Za-z0-9_]*)\\}$") | .v) // null;

def codex_http:
	((.headers // {}) | to_entries) as $all
	| ($all | map(select(.key == "Authorization" and (.value | test("^Bearer \\$\\{[A-Za-z_][A-Za-z0-9_]*\\}$"))))) as $bearer
	| ($all - $bearer) as $rest
	| ($rest | map(select(.value | test("\\$\\{") | not))) as $static
	| ($rest - $static) as $dyn
	| ($dyn | map(select(.value | envref == null))) as $bad
	| if $bad != [] then error("codex: header \($bad[0].key) must be \"${VAR}\" or \"Bearer ${VAR}\"") else . end
	| "url = \(.url | tojson)",
	  ($bearer[] | "bearer_token_env_var = \(.value | ltrimstr("Bearer ") | envref | tojson)"),
	  (if $static != [] then "http_headers = \($static | from_entries | tval)" else empty end),
	  (if $dyn != [] then "env_http_headers = \($dyn | map(.value |= envref) | from_entries | tval)" else empty end);

def codex_stdio:
	((.env // {}) | to_entries) as $all
	| ($all | map(select(.value | test("\\$\\{") | not))) as $static
	| ($all - $static) as $dyn
	| ($dyn | map(select((.value | envref) != .key))) as $bad
	| if $bad != [] then error("codex: env \($bad[0].key) must be static or \"${\($bad[0].key)}\"") else . end
	| "command = \(.command | tojson)",
	  (if .args then "args = \(.args | tval)" else empty end),
	  (if $dyn != [] then "env_vars = \($dyn | map(.key) | tval)" else empty end),
	  (if $static != [] then "env = \($static | from_entries | tval)" else empty end);

def codex:
	.mcpServers | to_entries[] | .key as $n | .value
	| "", "[mcp_servers.\($n | tkey)]", (if .url then codex_http else codex_stdio end);

def maki:
	"# Generated from config/agents/mcp.json by setup.d/agents/mcp.sh. Edit that file instead.",
	(.mcpServers | to_entries[] | .key as $n | .value
	| "", "[mcp.\($n | tkey)]",
	  (if .url then "url = \(.url | tojson)", (if .headers then "headers = \(.headers | tval)" else empty end)
	  else "command = \([.command] + (.args // []) | tval)", (if .env then "environment = \(.env | tval)" else empty end)
	  end));

def cursor:
	{mcpServers: (.mcpServers | map_values(del(.type) | walk(
		if type == "string" then gsub("\\$\\{(?<v>[A-Za-z_][A-Za-z0-9_]*)\\}"; "${env:\(.v)}") else . end)))};

def claude($n): .mcpServers[$n] | if .url and (.type | not) then .type = "http" else . end;
'

mcp_done() {
	printf '[ %s ] %s\n' "$(colorize green '✔')" "$1"
}

jq -e '[.. | strings | select(startswith("!"))] == []' "$MCP_SOURCE" >/dev/null ||
	fail "mcp.json uses a pi-only \"!cmd\" value; use \"\${VAR}\" instead"

mcp_servers=$(jq -r '.mcpServers | keys[]' "$MCP_SOURCE")
mcp_stale=$(printf '%s\n%s\n' "$(cat "$MCP_STATE" 2>/dev/null || true)" "$mcp_servers" | sort -u)

mcp_maki=$(jq -r "$MCP_JQ maki" "$MCP_SOURCE")
mcp_codex=$(jq -r "$MCP_JQ codex" "$MCP_SOURCE")
printf '%s\n' "$mcp_maki" >"$REPO_ROOT/config/maki/mcp.toml"
mcp_done "maki: config/maki/mcp.toml"

if [[ -d "$HOME/.cursor" ]]; then
	jq "$MCP_JQ cursor" "$MCP_SOURCE" >"$HOME/.cursor/mcp.json"
	mcp_done "cursor: ~/.cursor/mcp.json"
fi

if command -v claude >/dev/null; then
	for mcp_name in $mcp_stale; do
		claude mcp remove -s user "$mcp_name" >/dev/null 2>&1 || true
	done
	for mcp_name in $mcp_servers; do
		claude mcp add-json -s user "$mcp_name" "$(jq -c --arg n "$mcp_name" "$MCP_JQ claude(\$n)" "$MCP_SOURCE")" >/dev/null
	done
	mcp_done "claude: ~/.claude.json"
fi

if command -v codex >/dev/null && [[ -f "$HOME/.codex/config.toml" ]]; then
	for mcp_name in $mcp_stale; do
		codex mcp remove "$mcp_name" >/dev/null 2>&1 || true
	done
	printf '%s\n' "$mcp_codex" >>"$HOME/.codex/config.toml"
	mcp_done "codex: ~/.codex/config.toml"
fi

mkdir -p "$(dirname "$MCP_STATE")"
printf '%s\n' "$mcp_servers" >"$MCP_STATE"
