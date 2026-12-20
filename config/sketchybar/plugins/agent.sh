#!/bin/bash

# Most urgent agent, counts of the others and the popup list, from ~/.cache/agent-status/*.status.

source "$HOME/.config/sketchybar/colors.sh"
source "$HOME/.config/sketchybar/icons.sh"

case "$SENDER" in
mouse.clicked)
	sketchybar --set agent popup.drawing=toggle
	exit 0
	;;
mouse.exited | mouse.exited.global | front_app_switched)
	sketchybar --set agent popup.drawing=off
	exit 0
	;;
esac
[ "$NAME" = agent ] || exit 0

SOUND_ON=1
ATTENTION_SOUND="/System/Library/Sounds/Tink.aiff"
CACHE_DIR="$HOME/.cache/agent-status"
ATTN_SEEN="$CACHE_DIR/.attention-seen"
STALE=1800 # drop entries not updated for 30 min (agent likely died or lacks a close hook)

icon_for() { case "$1" in attention) printf '%s' "$AGENT_WAIT" ;; working) printf '%s' "$AGENT_WORKING" ;; idle) printf '%s' "$AGENT_IDLE" ;; esac; }
color_for() { case "$1" in attention) printf '%s' "$RED" ;; working) printf '%s' "$YELLOW" ;; idle) printf '%s' "$BLUE" ;; esac; }
agent_icon() { case "$1" in claude) printf '%s' "$AGENT_ICON_CLAUDE" ;; cursor) printf '%s' "$AGENT_ICON_CURSOR" ;; codex) printf '%s' "$AGENT_ICON_CODEX" ;; pi) printf '%s' "$AGENT_ICON_PI" ;; maki) printf '%s' "$AGENT_ICON_MAKI" ;; *) printf '%s' ":default:" ;; esac; }
agent_font() { case "$1" in pi | maki) printf '%s' "SF Pro:Semibold:$ICON_SIZE" ;; *) printf '%s' "sketchybar-app-font:Regular:$ICON_SIZE" ;; esac; }

NOW=$(date +%s)
LIVE_WINDOWS="$(tmux list-windows -a -F '#{session_name}:#{window_id}' 2>/dev/null)"
attention=()
working=()
idle=()
attn_keys=""

for f in "$CACHE_DIR"/*.status; do
	[ -f "$f" ] || continue
	IFS='|' read -r state agent epoch session window_id window_name <"$f" 2>/dev/null
	[ -n "$state" ] || continue

	# Drop entries whose tmux window is gone, whose process is gone (pi and maki key them by pid) or that went stale.
	pid=${window_id#"$agent"_}
	if { [ "$session" != local ] && ! grep -qxF "$session:$window_id" <<<"$LIVE_WINDOWS"; } ||
		{ [ "$session" = local ] && [[ $pid =~ ^[0-9]+$ ]] && ! kill -0 "$pid" 2>/dev/null; } ||
		[ $((NOW - ${epoch:-0})) -gt "$STALE" ]; then
		rm -f "$f"
		continue
	fi

	[ -n "$window_name" ] || window_name="$session"
	case "$state" in
	working) working+=("$epoch|$window_name|$agent") ;;
	attention)
		attention+=("$epoch|$window_name|$agent")
		attn_keys="$attn_keys $session:$window_id"
		;;
	idle) idle+=("$epoch|$window_name|$agent") ;;
	esac
done

# Most urgent state first, latest update first within a state.
ordered=()
add_state() {
	local state=$1 e
	shift
	[ "$#" -gt 0 ] || return 0
	while IFS= read -r e; do ordered+=("$e|$state"); done < <(printf '%s\n' "$@" | sort -t'|' -k1,1nr | cut -d'|' -f2-)
}
add_state attention "${attention[@]}"
add_state working "${working[@]}"
add_state idle "${idle[@]}"

# Counts per state, without the agent shown by name. Its own state's extras go next to the name.
n_attention=${#attention[@]} n_working=${#working[@]} n_idle=${#idle[@]}

if [ "${#ordered[@]}" -eq 0 ]; then
	sketchybar --set agent drawing=off popup.drawing=off
else
	IFS='|' read -r name agent state <<<"${ordered[0]}"
	case "$state" in
	attention) same=$((n_attention - 1)) n_attention=0 ;;
	working) same=$((n_working - 1)) n_working=0 ;;
	idle) same=$((n_idle - 1)) n_idle=0 ;;
	esac
	[ "$same" -gt 0 ] && name="$name +$same"
	color=$(color_for "$state")
	sketchybar --set agent drawing=on icon="$(icon_for "$state")" icon.color="$color" label="$name" label.color="$color"
fi

set_count() {
	if [ "$2" -gt 0 ]; then
		sketchybar --set "agent.$1" drawing=on label="$2"
	else
		sketchybar --set "agent.$1" drawing=off
	fi
}
set_count attention "$n_attention"
set_count working "$n_working"
set_count idle "$n_idle"

idx=1
for e in "${ordered[@]}"; do
	[ "$idx" -gt 8 ] && break
	IFS='|' read -r name agent state <<<"$e"
	case "$state" in attention) human="needs you" ;; working) human="working" ;; idle) human="idle" ;; esac
	sketchybar --set agent.row.$idx drawing=on \
		icon="$(agent_icon "$agent")" icon.font="$(agent_font "$agent")" icon.color="$(color_for "$state")" \
		label="$name · $human" label.color=$LABEL_COLOR
	idx=$((idx + 1))
done
while [ "$idx" -le 8 ]; do
	sketchybar --set agent.row.$idx drawing=off
	idx=$((idx + 1))
done

# Bounce and play a sound when an agent starts needing you.
prev_attn="$(cat "$ATTN_SEEN" 2>/dev/null)"
new_attention=0
for k in $attn_keys; do
	case " $prev_attn " in *" $k "*) ;; *) new_attention=1 ;; esac
done
printf '%s' "$attn_keys" >"$ATTN_SEEN"
if [ "$new_attention" -eq 1 ]; then
	sketchybar --animate tanh 20 --set agent y_offset=6 y_offset=0 >/dev/null 2>&1
	if [ "$SOUND_ON" -eq 1 ] && [ -f "$ATTENTION_SOUND" ]; then
		/usr/bin/afplay "$ATTENTION_SOUND" >/dev/null 2>&1 &
	fi
fi
