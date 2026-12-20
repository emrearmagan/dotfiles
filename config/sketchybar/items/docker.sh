#!/bin/bash

# Running Docker containers, hidden when nothing runs. Click for the list.

sketchybar --add item docker right \
	--set docker \
	drawing=off updates=on update_freq=10 \
	padding_left=3 padding_right=3 \
	icon="$DOCKER_ICON" icon.font="$ICON_FONT" icon.color=$BLUE label.font="$FONT:Semibold:11.0" label.padding_left=-1 \
	popup.align=right popup.height=22 \
	script="$PLUGIN_DIR/docker.sh" \
	--subscribe docker system_woke mouse.clicked mouse.exited mouse.exited.global front_app_switched

for i in 1 2 3 4 5 6; do
	sketchybar --add item docker.row.$i popup.docker \
		--set docker.row.$i drawing=off icon.drawing=off \
		label.font="JetBrainsMono Nerd Font:Medium:12.0" label.align=left \
		label.padding_left=14 label.padding_right=16 label.color=$LABEL_COLOR
done
