#!/usr/bin/env sh

# Icon and name of the focused app.

source "$CONFIG_DIR/icons.sh"
source "$CONFIG_DIR/plugins/icon_map_bg.sh"

if [ "$SENDER" = "front_app_switched" ]; then
	__icon_map "$INFO"
	ICON="$icon_result"
	font="sketchybar-app-font-bg"
	if [ "$ICON" = ":default:" ]; then
		ICON=$("$CONFIG_DIR/plugins/icon_map_fn.sh" "$INFO")
		font="sketchybar-app-font"
	fi
	sketchybar --set "$NAME" icon="$ICON" icon.font="$font:Regular:$ICON_SIZE" label="$INFO"
fi
