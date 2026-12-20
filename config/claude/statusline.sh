#!/bin/bash

# NOTE: This is one hell of a AI generated statusline based on my pi statusline...
#
# Claude's statusline, like pi's footer: tokens, a context bar and the 5h and weekly limits on the left,
# the session name and model on the right. Claude pipes the session in as JSON, see
# https://code.claude.com/docs/en/statusline for every field.
# Some ideas: https://github.com/Haleclipse/CCometixLine

MAUVE=$'\e[38;2;203;166;247m' YELLOW=$'\e[38;2;249;226;175m'
RED=$'\e[38;2;243;139;168m' DIM=$'\e[38;2;108;112;134m' RESET=$'\e[0m'
BAR_WIDTH=10

input=$(cat)
get() { jq -r "$1 // empty" <<<"$input"; }

# Yellow from 50%, red from 80%.
level() { if [ "$1" -ge 80 ]; then printf '%s' "$RED"; elif [ "$1" -ge 50 ]; then printf '%s' "$YELLOW"; else printf '%s' "$DIM"; fi; }
short() { awk -v n="$1" 'BEGIN { if (n >= 1e6) printf "%.1fM", n / 1e6; else if (n >= 1e3) printf "%.1fk", n / 1e3; else print n }'; }
width() {
	local LC_ALL=en_US.UTF-8 plain=$(sed $'s/\e\\[[0-9;]*m//g' <<<"$1")
	printf '%s' "${#plain}"
}
bar() {
	local pct=${1%.*} full="" empty="" i
	for ((i = 0; i < BAR_WIDTH; i++)); do
		if [ "$i" -lt $((pct * BAR_WIDTH / 100)) ]; then full+="━"; else empty+="─"; fi
	done
	printf '%s%s%s%s %s%s%%' "$(level "$pct")" "$full" "$DIM" "$empty" "$(level "$pct")" "$pct"
}

# Left: tokens, the context bar, then the 5h and weekly limits (or the cost on an API key).
left="${DIM}$(short "$(get '.context_window.total_input_tokens // 0')")/$(short "$(get '.context_window.context_window_size // 0')")"
left+=" $(bar "$(get '.context_window.used_percentage // 0')")"
if [ -n "$(get .rate_limits)" ]; then
	five=$(get '.rate_limits.five_hour.used_percentage // 0') week=$(get '.rate_limits.seven_day.used_percentage // 0')
	left+="  $(level "${five%.*}")5h ${five%.*}%  $(level "${week%.*}")7d ${week%.*}%"
else
	left+="  ${DIM}\$$(printf '%.2f' "$(get '.cost.total_cost_usd // 0')")"
fi

# Right: the session name and the model with its effort.
name=$(get .session_name) effort=$(get .effort.level)
right="${name:+${DIM}${name} - }${MAUVE}$(get .model.display_name)${effort:+ ($effort)}"

# Claude keeps 4 columns for its own padding.
gap=$((${COLUMNS:-80} - 4 - $(width "$left") - $(width "$right")))
[ "$gap" -ge 2 ] || gap=2
printf '%s%*s%s%s\n' "$left" "$gap" "" "$right" "$RESET"
