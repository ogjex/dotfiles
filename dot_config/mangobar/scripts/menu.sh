#!/bin/sh
# mangobar menu helper: menu.sh <prompt>  (choices on stdin, pick on stdout)
# fuzzel opens under the bar in the top-right corner; wmenu (full width) is the fallback.
p=${1:-">"}
if [ -n "$MENU" ]; then
    exec $MENU
elif command -v fuzzel >/dev/null; then
    exec fuzzel --dmenu --anchor top-right --x-margin 10 --y-margin 45 --lines 8 --width 32 \
        --minimal-lines --prompt "$p " --font JetBrainsMono:size=12:weight=bold \
        -b 4A4234ff -t EDE4D3ff -s D8A98Bff -S 4A4234ff -m D8A98Bff -M 4A4234ff -C D8A98Bff
else
    exec wmenu -l 10 -i -p "$p" -M 4A4234 -m EDE4D3 -S D8A98B -s 4A4234
fi
