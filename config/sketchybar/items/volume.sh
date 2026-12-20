#!/bin/bash

# Speaker icon and a slider that pops out when the volume changes.

volume_slider=(
	script="$PLUGIN_DIR/volume.sh"
	updates=on
	label.drawing=off
	icon.drawing=off
	slider.highlight_color=$BLUE
	slider.background.height=5
	slider.background.corner_radius=3
	slider.background.color=$BACKGROUND_2
	slider.knob=$KNOB
	slider.knob.drawing=off
	padding_left=0
	padding_right=0
)

volume_icon=(
	click_script="$PLUGIN_DIR/volume_click.sh"
	padding_left=3
	padding_right=3
	icon.drawing=off
	label.font="$ICON_FONT"
)

sketchybar --add slider volume right \
	--set volume "${volume_slider[@]}" \
	--subscribe volume volume_change \
	mouse.clicked \
	mouse.entered \
	mouse.exited \
	\
	--add item volume_icon right \
	--set volume_icon "${volume_icon[@]}"
