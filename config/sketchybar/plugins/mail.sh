#!/bin/bash

# Unread mail from Spark's Dock badge.

source "$HOME/.config/sketchybar/colors.sh"
source "$HOME/.config/sketchybar/icons.sh"

if ! pgrep -xq "Spark Desktop"; then
	sketchybar --set "$NAME" icon=$MAIL label="-" label.drawing=on icon.color=$LABEL_COLOR
	exit 0
fi

COUNT=$(lsappinfo info -only StatusLabel "Spark Desktop" | sed -n 's/.*"label"="\([^"]*\)".*/\1/p')

if [ -z "$COUNT" ]; then
	sketchybar --set "$NAME" icon=$MAIL label.drawing=off icon.color=$LABEL_COLOR
else
	sketchybar --set "$NAME" icon=$MAIL label="$COUNT" label.drawing=on icon.color=$BLUE
fi
