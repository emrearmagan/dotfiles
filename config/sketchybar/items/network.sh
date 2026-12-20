#!/bin/bash

# Upload (red) over download (blue). Click for IPs and router, click a row to copy it.

# Fixed widths keep both rows left-aligned whatever the numbers are.
speed=(
	icon.font="$NERD_FONT:Regular:10.0" icon.padding_right=0 icon.width=10
	label.font="$FONT:Bold:9.0" label.width=30 label.align=left
	padding_left=-5
	script="$PLUGIN_DIR/network.sh"
)

sketchybar --add item network.up right \
	--set network.up "${speed[@]}" width=0 y_offset=4 icon=$NETWORK_UP \
	--subscribe network.up mouse.clicked

sketchybar --add item network right \
	--set network "${speed[@]}" y_offset=-4 icon=$NETWORK_DOWN \
	update_freq=5 popup.align=right popup.height=22 \
	--subscribe network mouse.clicked mouse.exited mouse.exited.global front_app_switched

for i in 1 2 3 4 5; do
	sketchybar --add item network.row.$i popup.network \
		--set network.row.$i icon.drawing=off \
		label.font="JetBrainsMono Nerd Font:Medium:12.0" label.align=left \
		label.padding_left=14 label.padding_right=16 label.color=$LABEL_COLOR \
		script="$PLUGIN_DIR/network.sh" \
		--subscribe network.row.$i mouse.clicked
done
