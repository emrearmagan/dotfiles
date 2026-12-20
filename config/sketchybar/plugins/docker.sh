#!/usr/bin/env bash

# Running container count, hidden when nothing runs. Click for the list.

source "$HOME/.config/sketchybar/colors.sh"

# Docker Desktop installs its CLI outside sketchybar's PATH.
PATH="/usr/local/bin:$PATH"

update() {
	local names count
	if ! names=$(docker ps --format '{{.Names}}' 2>/dev/null); then
		sketchybar --set docker drawing=off popup.drawing=off
		return
	fi
	count=$(printf '%s' "$names" | grep -c .)
	if [ "$count" -gt 0 ]; then
		sketchybar --set docker drawing=on label="$count"
	else
		sketchybar --set docker drawing=off popup.drawing=off
	fi
}

update_rows() {
	local i=1 name status
	while IFS=$'\t' read -r name status; do
		[ -n "$name" ] || continue
		[ "$i" -le 6 ] || break
		sketchybar --set docker.row.$i drawing=on label="$(printf '%-24s %s' "$name" "$status")"
		i=$((i + 1))
	done <<<"$(docker ps --format '{{.Names}}\t{{.Status}}' 2>/dev/null)"
	while [ "$i" -le 6 ]; do
		sketchybar --set docker.row.$i drawing=off
		i=$((i + 1))
	done
}

case "$SENDER" in
mouse.clicked)
	update_rows
	sketchybar --set docker popup.drawing=toggle
	;;
mouse.exited | mouse.exited.global | front_app_switched)
	sketchybar --set docker popup.drawing=off
	;;
*)
	update
	;;
esac
