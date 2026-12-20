#!/usr/bin/env bash

# CPU over RAM, plus the busiest process when it gets high. Click for details.

source "$HOME/.config/sketchybar/colors.sh"

LABEL_PADDING=3 # sketchybarrc's default label.padding_right
MAX_NAME=12

top_process() {
	ps -A -r -o %cpu=,comm= 2>/dev/null | head -1
}

top_memory_process() {
	ps -A -m -o %mem=,comm= 2>/dev/null | head -1
}

# "12.3 /path/to/com.apple.Foo" -> "Foo", cut to MAX_NAME characters.
process_name() {
	awk -v max="$MAX_NAME" '{
		$1 = ""; sub(/^ /, ""); sub(/.*\//, ""); sub(/com\.apple\./, "")
		if (length($0) > max) printf "%s…", substr($0, 1, max); else printf "%s", $0
	}'
}

used_memory_percent() {
	vm_stat | awk -v total="$(sysctl -n hw.memsize)" '
		/page size of/ { page_size = $8 }
		/Anonymous pages:/ { anonymous = $3 }
		/Pages purgeable:/ { purgeable = $3 }
		/Pages wired down:/ { wired = $4 }
		/Pages occupied by compressor:/ { compressed = $5 }
		END {
			if (total <= 0 || page_size <= 0 || anonymous == "" || purgeable == "" || wired == "" || compressed == "") exit 1
			# Exclude reclaimable memory; count compressed pages by their physical size.
			printf "%.0f", (anonymous - purgeable + wired + compressed) * page_size / total * 100
		}'
}

# White normally, yellow from $2, red from $3.
level_color() {
	if [ "$1" -ge "$3" ]; then printf '%s' "$RED"; elif [ "$1" -ge "$2" ]; then printf '%s' "$YELLOW"; else printf '%s' "$WHITE"; fi
}

# Width of a row without the padding align_rows added to it.
text_width() {
	sketchybar --query "$1" | jq --argjson base "$LABEL_PADDING" \
		'([.bounding_rects[]?.size[0]] | max // 0) - (.label.padding_right - $base) | floor'
}

# Both rows share one slot (cpu.top has width=0), so pad the shorter one to keep them left-aligned.
align_rows() {
	local top bottom
	sleep 0.05 # let sketchybar lay out the new labels before measuring
	top=$(text_width cpu.top)
	bottom=$(text_width cpu)
	sketchybar --set cpu.top label.padding_right=$((LABEL_PADDING + (bottom > top ? bottom - top : 0))) \
		--set cpu label.padding_right=$((LABEL_PADDING + (top > bottom ? top - bottom : 0)))
}

update_summary() {
	local user sys cpu mem cpu_label mem_label name
	read -r user sys <<<"$(top -l 1 -n 0 2>/dev/null | awk '/CPU usage/{u=$3;s=$5} END{gsub(/%/,"",u);gsub(/%/,"",s);print u, s}')"
	cpu=$(awk "BEGIN{printf \"%.0f\", ${user:-0}+${sys:-0}}")
	mem=$(used_memory_percent) || return

	cpu_label="${cpu}%"
	if [ "$cpu" -ge 50 ]; then
		name=$(top_process | process_name)
		[ -z "$name" ] || cpu_label="$cpu_label $name"
	fi

	mem_label="${mem}%"
	if [ "$mem" -ge 80 ]; then
		name=$(top_memory_process | process_name)
		[ -z "$name" ] || mem_label="$mem_label $name"
	fi

	sketchybar --set cpu.top label="$cpu_label" label.color="$(level_color "$cpu" 50 80)" \
		--set cpu label="$mem_label" label.color="$(level_color "$mem" 80 90)" \
		--set cpu.row.1 label="CPU   ${cpu}%" \
		--set cpu.row.2 label="RAM   ${mem}%"
	align_rows
}

update_details() {
	davail=$(df -h / | awk 'NR==2 {print $4}')
	davail=${davail%i}

	top_proc=$(top_process |
		awk '{c=$1; $1=""; sub(/^ /,""); sub(/.*\//,""); sub(/com\.apple\./,""); printf "%s %.0f%%", $0, c}')

	sketchybar --set cpu.row.3 label="SSD   ${davail} free" \
		--set cpu.row.4 label="TOP   ${top_proc}"
}

case "$SENDER" in
mouse.clicked)
	update_details
	sketchybar --set cpu popup.drawing=toggle
	;;
mouse.exited | mouse.exited.global | front_app_switched)
	sketchybar --set cpu popup.drawing=off
	;;
*)
	update_summary
	;;
esac
