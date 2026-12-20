#!/usr/bin/env sh

# Icon and name of the focused app.

sketchybar --add item window_title left \
	--set window_title script="$PLUGIN_DIR/front_app.sh" \
	icon.font="sketchybar-app-font-bg:Regular:$ICON_SIZE" \
	icon.drawing=on \
	label.color=$TEXT \
	--subscribe window_title front_app_switched
