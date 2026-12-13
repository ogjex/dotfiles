#!/bin/sh
# mangobar brightness: backlight.sh menu|cycle
#   menu   pick 10/25/50/75/100%
#   cycle  +20% from the current value; at 100% wraps to 10%
dir=$(dirname "$0")
cur() { brightnessctl -m | awk -F, '{ sub(/%/, "", $4); print $4; exit }'; }
note() { notify-send -a mangobar -t 1500 -h string:x-dunst-stack-tag:mangobar-info "$1" 2>/dev/null; }

case $1 in
menu)
    pick=$(printf '%s\n' 100% 75% 50% 25% 10% | sh "$dir/menu.sh" "Brightness ($(cur)%):") || exit 0
    n=${pick%\%}
    case $n in ''|*[!0-9]*) exit 0 ;; esac
    ;;
cycle)
    c=$(cur)
    if [ "$c" -ge 100 ]; then n=10; else n=$((c + 20)); [ "$n" -gt 100 ] && n=100; fi
    ;;
*) echo "usage: $0 menu|cycle" >&2; exit 1 ;;
esac
brightnessctl -q set "$n%"
note "󰃟 $n%"
