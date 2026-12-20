#!/bin/bash

# Battery level.

battery=(
	script="$PLUGIN_DIR/battery.sh"
	icon.font="$ICON_FONT"
	padding_left=3
	padding_right=3
	label.drawing=off
	update_freq=120
	updates=on
)

sketchybar --add item battery right \
	--set battery "${battery[@]}" \
	--subscribe battery power_source_change system_woke
