#!/bin/bash
# Unread mail from Spark; click to open Spark.

mail=(
	icon=$MAIL
	icon.font="$ICON_FONT"
	icon.color=$LABEL_COLOR
	label.font="$FONT:Semibold:11.0"
	label.padding_left=-1
	label.drawing=off
	script="$PLUGIN_DIR/mail.sh"
	click_script="$HOME/.config/skhd/spark-toggle"
	update_freq=30
	padding_left=3
	padding_right=3
)

sketchybar --add item mail right \
	--set mail "${mail[@]}" \
	--subscribe mail system_woke
