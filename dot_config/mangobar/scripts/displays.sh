#!/bin/sh
# mangobar displays pill: "󰍺 2" when more than one screen is connected, else
# nothing (an empty pill is hidden). Reads sysfs, so it needs no extra tools.
SYS=${SYS_DIR:-/sys}
n=0
for s in "$SYS"/class/drm/card*-*/status; do
    [ "$(cat "$s" 2>/dev/null)" = connected ] && n=$((n + 1))
done
[ "$n" -gt 1 ] && echo "󰍺 $n"
exit 0
