#!/bin/sh
# mangobar volume: volume.sh menu|toggle|right
#   menu   pick 0/25/50/75/100%
#   toggle mute; unmute restores the last level (also when volume is 0)
#   right  single right-click = menu, double right-click = toggle
dir=$(dirname "$0")
run=${XDG_RUNTIME_DIR:-/tmp}
last="$run/mangobar-volume-last"
stamp="$run/mangobar-volume-click"
DOUBLE_MS=${DOUBLE_MS:-350}
SINK=@DEFAULT_SINK@

vol()   { pactl get-sink-volume $SINK | awk '{ for (i = 1; i <= NF; i++) if ($i ~ /%$/) { sub(/%/, "", $i); print $i; exit } }'; }
muted() { pactl get-sink-mute $SINK | grep -q yes; }
note()  { notify-send -a mangobar -t 1500 -h string:x-dunst-stack-tag:mangobar-info "$1" 2>/dev/null; }

toggle() {
    v=$(vol)
    if ! muted && [ "${v:-0}" -gt 0 ]; then
        echo "$v" > "$last"
        pactl set-sink-mute $SINK 1
        note "󰝟 Muted"
    else
        l=$(cat "$last" 2>/dev/null); [ "${l:-0}" -gt 0 ] || l=50
        [ "${v:-0}" -gt 0 ] || pactl set-sink-volume $SINK "$l%"
        pactl set-sink-mute $SINK 0
        note "󰕾 $(vol)%"
    fi
}

menu() {
    v="$(vol)%"; muted && v="$v, muted"
    pick=$(printf '%s\n' 100% 75% 50% 25% 0% | sh "$dir/menu.sh" "Volume ($v):") || exit 0
    n=${pick%\%}
    case $n in ''|*[!0-9]*) exit 0 ;; esac
    pactl set-sink-volume $SINK "$n%"
    if [ "$n" -gt 0 ]; then
        echo "$n" > "$last"
        pactl set-sink-mute $SINK 0
    fi
    note "󰕾 $n%"
}

case $1 in
menu)   menu ;;
toggle) toggle ;;
right)
    now=$(date +%s%3N)
    prev=$(cat "$stamp" 2>/dev/null)
    if [ -n "$prev" ] && [ $((now - prev)) -lt "$DOUBLE_MS" ]; then
        rm -f "$stamp"; toggle; exit 0
    fi
    echo "$now" > "$stamp"
    sleep "$(awk -v ms="$DOUBLE_MS" 'BEGIN { print ms / 1000 }')"
    # A second click within the window removed the stamp and handled it.
    [ "$(cat "$stamp" 2>/dev/null)" = "$now" ] || exit 0
    rm -f "$stamp"; menu ;;
*) echo "usage: $0 menu|toggle|right" >&2; exit 1 ;;
esac
