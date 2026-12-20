#!/bin/bash

# Open taskbook tasks.

taskbook=(
	update_freq=60
	padding_left=3
	padding_right=3
	icon.font="$ICON_FONT"
	icon=$TASK
	icon.color=$BLUE
	label=$LOADING
	script="$PLUGIN_DIR/taskbook.sh"
)

sketchybar --add item taskbook right \
	--set taskbook "${taskbook[@]}" \
	--subscribe taskbook system_woke
