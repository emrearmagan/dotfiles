#!/usr/bin/env sh

# Today's date in a box.

sketchybar --add item calendar right \
	--set calendar \
	update_freq=60 \
	icon="$CALENDAR" \
	icon.color=$PEACH \
	icon.font="$ICON_FONT" \
	icon.padding_left=6 \
	icon.padding_right=6 \
	label.color=$TEXT \
	label.font="$FONT:Semibold:13.0" \
	label.padding_left=4 \
	label.padding_right=4 \
	background.color=$BACKGROUND_1 \
	background.height=26 \
	background.corner_radius=8 \
	script="$PLUGIN_DIR/calendar.sh"
