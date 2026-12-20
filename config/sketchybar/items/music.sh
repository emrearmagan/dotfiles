#!/bin/bash

# What's playing in Apple Music, hidden when nothing plays. Click to play/pause.

sketchybar --add item music right \
	--set music drawing=off updates=on update_freq=15 \
	icon="$MUSIC_PLAY" icon.color=$WHITE icon.font="$ICON_FONT" \
	label.font="$FONT:Semibold:$FONT_SIZE" label.align=left \
	scroll_texts=on label.scroll_duration=200 label.max_chars=25 \
	padding_left=6 padding_right=6 \
	script="$PLUGIN_DIR/music.sh" \
	click_script="osascript -e 'tell application \"Music\" to playpause'; $PLUGIN_DIR/music.sh" \
	--subscribe music system_woke
