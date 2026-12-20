#!/usr/bin/env bash

# Generate each agent's subagents from config/agents/agents/*.md.
#   claude: config/claude/agents
#   pi:     config/pi/agents
#   maki:   config/maki/agents
# Plain keys are the OpenAI defaults pi and maki share. "pi.", "maki." and "claude." keys are for that agent only;
# Claude takes just name and description from the plain keys.
#
# Runs as part of ./setup --tag agents.

AGENTS_SOURCE="$REPO_ROOT/config/agents/agents"

render_agent() {
	awk -v tool="$1" -v source="config/agents/agents/${2##*/}" '
		function key_of(line) { sub(/:.*/, "", line); return line }
		NR == 1 && $0 == "---" { front = 1; next }
		front && $0 == "---" {
			print "---"
			print "# Generated from " source " by setup.d/agents/subagents.sh. Edit that file instead."
			for (i = 1; i <= n; i++) {
				k = keys[i]
				if (k in own) { print own[k]; used[k] = 1 }
				else if (tool != "claude" || k == "name" || k == "description") print shared[i]
			}
			for (i = 1; i <= m; i++) if (!(own_keys[i] in used)) print own[own_keys[i]]
			print "---"
			front = 0
			next
		}
		front {
			k = key_of($0)
			if (k !~ /\./) { keys[++n] = k; shared[n] = $0 }
			else if (index(k, tool ".") == 1) { line = substr($0, length(tool) + 2); own[key_of(line)] = line; own_keys[++m] = key_of(line) }
			next
		}
		{ print }
	' "$2"
}

for agents_tool in claude pi maki; do
	agents_out="$REPO_ROOT/config/$agents_tool/agents"
	mkdir -p "$agents_out"
	rm -f "$agents_out"/*.md
	for agents_file in "$AGENTS_SOURCE"/*.md; do
		render_agent "$agents_tool" "$agents_file" >"$agents_out/${agents_file##*/}"
	done
	printf '[ %s ] %s\n' "$(colorize green '✔')" "$agents_tool: config/$agents_tool/agents"
done
