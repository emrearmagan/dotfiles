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
# Per server: "enabled": false, and "oauth": {clientId, callbackPort, callbackUrl} for HTTP servers.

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

def callback:
	capture("^http://(?<host>localhost|127\\.0\\.0\\.1|\\[::1\\])(?::(?<port>[0-9]+))?(?<path>/[^?#[:space:]]*)?$")
		// error("expected an HTTP loopback callback URL")
	| .path //= "/";

def normalize_oauth:
	if type != "object" then error("oauth must be an object") end
	| (keys - ["clientId", "callbackPort", "callbackUrl"]) as $extra
	| if $extra != [] then error("unsupported OAuth fields: \($extra | join(", "))") end
	| if has("clientId") and (.clientId | type != "string" or . == "") then error("invalid clientId") end
	| if has("callbackUrl") then
		(.callbackUrl | callback) as $url
		| if $url.port then
			if has("callbackPort") and .callbackPort != ($url.port | tonumber) then error("callback port mismatch") end
			| .callbackPort = ($url.port | tonumber)
		  elif has("callbackPort") then .callbackUrl = "http://\($url.host):\(.callbackPort)\($url.path)"
		  end
	  end
	| if has("callbackPort") and (.callbackPort | type != "number" or . < 1 or . > 65535 or . != floor) then
		error("invalid callbackPort")
	  end;

def normalize:
	.mcpServers |= with_entries(.key as $name | .value |= (
		if has("enabled") and (.enabled | type) != "boolean" then error("\($name): invalid enabled flag") end
		| if has("oauth") then
			if (.url | type) != "string" then error("\($name): OAuth requires HTTP") end
			| .oauth |= (try normalize_oauth catch error("\($name): \(.)"))
		  end));

def oauth_fields:
	.oauth | with_entries(.key |= ({clientId: "client_id", callbackPort: "callback_port", callbackUrl: "callback_url"}[.]));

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
	| "", "[mcp_servers.\($n | tkey)]",
	  (if has("enabled") then "enabled = \(.enabled)" else empty end),
	  (if .url then codex_http else codex_stdio end),
	  (if .oauth then "oauth = \(oauth_fields | tval)" else empty end);

def maki_oauth:
	oauth_fields
	| if .callback_url then
		(.callback_url | callback) as $url
		| del(.callback_url) + {callback_hostname: $url.host, callback_path: $url.path}
	  end;

def maki:
	"# Generated from config/agents/mcp.json by setup.d/agents/mcp.sh. Edit that file instead.",
	(.mcpServers | to_entries[] | .key as $n | .value
	| "", "[mcp.\($n | tkey)]",
	  (if has("enabled") then "enabled = \(.enabled)" else empty end),
	  (if .oauth then "oauth = \(maki_oauth | tval)" else empty end),
	  (if .url then "url = \(.url | tojson)", (if .headers then "headers = \(.headers | tval)" else empty end)
	  else "command = \([.command] + (.args // []) | tval)", (if .env then "environment = \(.env | tval)" else empty end)
	  end));

# Claude and Cursor have no enabled flag and take no callback URL.
def portable:
	.mcpServers
	| with_entries(select(.value.enabled != false))
	| map_values(
		with_entries(select(.key | IN("type", "url", "headers", "command", "args", "env", "oauth")))
		| if .oauth then .oauth |= del(.callbackUrl) end);

def cursor:
	{mcpServers: (portable | map_values(del(.type)) | walk(
		if type == "string" then gsub("\\$\\{(?<v>[A-Za-z_][A-Za-z0-9_]*)\\}"; "${env:\(.v)}") else . end))};

def claude:
	portable | map_values(.type //= (if .url then "http" else "stdio" end));
'

mcp_done() {
	printf '[ %s ] %s\n' "$(colorize green '✔')" "$1"
}

mcp_warn() {
	printf 'Warning: %s\n' "$1" >&2
}

jq -e '[.. | strings | select(startswith("!"))] == []' "$MCP_SOURCE" >/dev/null ||
	fail "mcp.json uses a pi-only \"!cmd\" value; use \"\${VAR}\" instead"

# Convert everything first, so a bad mcp.json stops before any agent config is written.
mcp_config=$(jq "$MCP_JQ normalize" "$MCP_SOURCE") || fail "mcp.json cannot be converted safely"
mcp_maki=$(jq -r "$MCP_JQ maki" <<<"$mcp_config")
mcp_codex=$(jq -r "$MCP_JQ codex" <<<"$mcp_config")
mcp_cursor=$(jq "$MCP_JQ cursor" <<<"$mcp_config")
mcp_claude=$(jq "$MCP_JQ claude" <<<"$mcp_config")

mcp_servers=$(jq -r '.mcpServers | keys[]' <<<"$mcp_config")
mcp_stale=$(printf '%s\n%s\n' "$(cat "$MCP_STATE" 2>/dev/null || true)" "$mcp_servers" | sort -u)

printf '%s\n' "$mcp_maki" >"$REPO_ROOT/config/maki/mcp.toml"
mcp_done "maki: config/maki/mcp.toml"

if [[ -d "$HOME/.cursor" ]]; then
	if jq -e '.mcpServers | any(.oauth)' <<<"$mcp_cursor" >/dev/null; then
		mcp_warn "Cursor static-client OAuth fields are unverified; confirm its login and registered redirect URI separately."
	fi
	printf '%s\n' "$mcp_cursor" >"$HOME/.cursor/mcp.json"
	mcp_done "cursor: ~/.cursor/mcp.json"
fi

if command -v claude >/dev/null; then
	if jq -e '.mcpServers | any(.enabled != false and .oauth.callbackUrl)' <<<"$mcp_config" >/dev/null; then
		mcp_warn "Claude uses its own callback host and path; only the port is configurable."
	fi
	for mcp_name in $mcp_stale; do
		claude mcp remove -s user "$mcp_name" >/dev/null 2>&1 || true
	done
	while IFS=$'\t' read -r mcp_name mcp_json; do
		claude mcp add-json -s user "$mcp_name" "$mcp_json" >/dev/null
	done < <(jq -r 'to_entries[] | "\(.key)\t\(.value | tojson)"' <<<"$mcp_claude")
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
