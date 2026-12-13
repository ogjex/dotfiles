#!/bin/sh
# mangobar sound: pick the audio output in a menu, then move playing streams to it.
# fuzzel opens under the bar in the top-right corner; wmenu (full width) is the fallback.
if [ -z "$MENU" ] && command -v fuzzel >/dev/null; then
    MENU="fuzzel --dmenu --anchor top-right --x-margin 10 --y-margin 45 --lines 8 --width 32
        --minimal-lines --prompt Output: --font JetBrainsMono:size=12:weight=bold
        -b 4A4234ff -t EDE4D3ff -s D8A98Bff -S 4A4234ff -m D8A98Bff -M 4A4234ff -C D8A98Bff"
fi
MENU=${MENU:-wmenu -l 10 -i -p Output: -M 4A4234 -m EDE4D3 -S D8A98B -s 4A4234}

current=$(pactl get-default-sink)
list=$(pactl list sinks | awk -v cur="$current" '
    /^\tName: /        { name = $2 }
    /^\tDescription: / { sub(/^\tDescription: /, ""); printf "%s%s\t%s\n", (name == cur ? "* " : "  "), $0, name }')
[ -n "$list" ] || exit 0

pick=$(printf '%s\n' "$list" | cut -f1 | $MENU) || exit 0
sink=$(printf '%s\n' "$list" | awk -F'\t' -v p="$pick" '$1 == p { print $2; exit }')
[ -n "$sink" ] || exit 0

pactl set-default-sink "$sink"
pactl list short sink-inputs | cut -f1 | while read -r id; do
    pactl move-sink-input "$id" "$sink"
done
notify-send -a mangobar -t 2000 -h string:x-dunst-stack-tag:mangobar-info "󰓃 Audio output" "${pick#??}"
