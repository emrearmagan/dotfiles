#!/bin/bash

# CPU over RAM in one slot, plus the busiest process when it gets high. Click for details.

row=(
	icon.font="$FONT:Bold:8.0" icon.color=$OVERLAY1 icon.padding_right=2 icon.width=22
	label.font="$FONT:Bold:9.0" label.align=left
	script="$PLUGIN_DIR/cpu.sh"
)

sketchybar --add item cpu.top right \
	--set cpu.top "${row[@]}" width=0 y_offset=4 icon=CPU \
	--subscribe cpu.top mouse.clicked

sketchybar --add item cpu right \
	--set cpu "${row[@]}" y_offset=-4 padding_left=3 icon=RAM \
	update_freq=5 \
	popup.align=right popup.height=22 \
	--subscribe cpu mouse.clicked mouse.exited mouse.exited.global front_app_switched

# Popup rows (monospace so the columns line up).
for i in 1 2 3 4; do
	sketchybar --add item cpu.row.$i popup.cpu \
		--set cpu.row.$i icon.drawing=off \
		label.font="JetBrainsMono Nerd Font:Medium:12.0" label.align=left \
		label.padding_left=14 label.padding_right=16 label.color=$LABEL_COLOR
done
