#!/bin/bash

# Most urgent coding agent by name, then how many others need you, work or idle. Click for all of them.

sketchybar --add event agent_status_change

subs=(mouse.clicked mouse.exited mouse.exited.global front_app_switched)

sketchybar --add item agent left \
	--set agent drawing=off updates=on update_freq=30 \
	icon.font="$NERD_FONT:Regular:14.0" \
	padding_left=9 padding_right=4 \
	popup.align=left popup.height=26 \
	script="$PLUGIN_DIR/agent.sh" \
	--subscribe agent agent_status_change system_woke "${subs[@]}"

for state in attention working idle; do
	case $state in
	attention) icon=$AGENT_WAIT color=$RED ;;
	working) icon=$AGENT_WORKING color=$YELLOW ;;
	idle) icon=$AGENT_IDLE color=$BLUE ;;
	esac
	sketchybar --add item agent.$state left \
		--set agent.$state drawing=off \
		icon="$icon" icon.color=$color icon.font="$NERD_FONT:Regular:10.0" \
		label.color=$color label.font="$FONT:Semibold:10.0" label.padding_left=0 \
		padding_left=0 padding_right=2 \
		script="$PLUGIN_DIR/agent.sh" \
		--subscribe agent.$state "${subs[@]}"
done

for i in $(seq 1 8); do
	sketchybar --add item agent.row.$i popup.agent \
		--set agent.row.$i drawing=off icon.padding_left=10 \
		label.font="$FONT:Semibold:$FONT_SIZE" label.padding_right=12 \
		click_script="sketchybar --set agent popup.drawing=off"
done
