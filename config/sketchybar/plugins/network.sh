#!/usr/bin/env bash

# Upload and download speed. Click for IPs and router, click a row to copy it.

source "$HOME/.config/sketchybar/colors.sh"

STATE="${TMPDIR:-/tmp}/sketchybar_network"

default_route() {
	route -n get default 2>/dev/null | awk -v key="$1:" '$1 == key {print $2}'
}

human() {
	awk -v b="$1" 'BEGIN {
		if (b >= 1048576) printf "%.1fM", b / 1048576
		else if (b >= 1024) printf "%.0fK", b / 1024
		else printf "%dB", b
	}'
}

# Grey while idle, otherwise the given color.
speed_color() {
	if (($1 > 0)); then printf '%s' "$2"; else printf '%s' "$OVERLAY1"; fi
}

update_speed() {
	local iface now rx tx prev_t prev_rx prev_tx dt down up down_color up_color
	iface=$(default_route interface)
	if [ -z "$iface" ]; then
		sketchybar --set network.up label="" icon.color=$RED \
			--set network label="offline" label.color=$RED icon.color=$RED
		rm -f "$STATE"
		return
	fi

	now=$(date +%s)
	read -r rx tx <<<"$(netstat -ibn -I "$iface" | awk '/<Link#/ {print $7, $10; exit}')"
	read -r prev_t prev_rx prev_tx <"$STATE" 2>/dev/null
	printf '%s %s %s\n' "$now" "$rx" "$tx" >"$STATE"

	dt=$((now - ${prev_t:-now}))
	((dt > 0)) || return
	down=$(((rx - prev_rx) / dt))
	up=$(((tx - prev_tx) / dt))
	down_color=$(speed_color "$down" "$BLUE")
	up_color=$(speed_color "$up" "$RED")
	sketchybar --set network.up label="$(human "$up")" icon.color="$up_color" label.color="$up_color" \
		--set network label="$(human "$down")" icon.color="$down_color" label.color="$down_color"
}

update_details() {
	local iface port ssid connection public
	iface=$(default_route interface)
	port=$(networksetup -listallhardwareports | awk -v dev="$iface" '/^Hardware Port:/ {sub(/^Hardware Port: /, ""); p = $0} $0 == "Device: " dev {print p}')
	ssid=$(ipconfig getsummary "$iface" 2>/dev/null | awk -F ' SSID : ' '/ SSID : / {print $2}')
	connection="${port:-$iface}${ssid:+ $ssid} ($iface)"
	public=$(curl --max-time 3 -fsS https://ifconfig.me/ip 2>/dev/null)

	sketchybar --set network.row.1 label="$(printf '%-8s %s' Network "${iface:+$connection}")" \
		--set network.row.2 label="$(printf '%-8s %s' Local "$(ipconfig getifaddr "$iface" 2>/dev/null)")" \
		--set network.row.3 label="$(printf '%-8s %s' Public "${public:-n/a}")" \
		--set network.row.4 label="$(printf '%-8s %s' Router "$(default_route gateway)")" \
		--set network.row.5 label="$(printf '%-8s %s' Host "$(scutil --get LocalHostName).local")"
}

case "$NAME" in
network.row.*)
	sketchybar --query "$NAME" | jq -r '.label.value' | awk '{print $NF}' | tr -d '\n' | pbcopy
	sketchybar --set network popup.drawing=off
	exit
	;;
esac

case "$SENDER" in
mouse.clicked)
	update_details
	sketchybar --set network popup.drawing=toggle
	;;
mouse.exited | mouse.exited.global | front_app_switched)
	sketchybar --set network popup.drawing=off
	;;
*)
	update_speed
	;;
esac
