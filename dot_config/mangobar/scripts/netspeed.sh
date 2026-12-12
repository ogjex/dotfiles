#!/bin/sh
# mangobar net speed: "↓1.2M ↑34K" (bytes/s) for the default-route interface.
# Stores the previous sample in a state file, so it never sleeps.
iface=$(awk '$2 == "00000000" { print $1; exit }' /proc/net/route)
[ -n "$iface" ] || { echo "↓- ↑-"; exit 0; }

state="${XDG_RUNTIME_DIR:-/tmp}/mangobar-netspeed"
read -r up_t _ < /proc/uptime
set -- $(awk -v i="$iface:" '$1 == i { print $2, $10 }' /proc/net/dev)
rx=$1 tx=$2

prev=$(cat "$state" 2>/dev/null)
echo "$iface $up_t $rx $tx" > "$state"

echo "$prev" | awk -v i="$iface" -v t="$up_t" -v rx="$rx" -v tx="$tx" '
function h(b) { b /= 1024; return b < 1000 ? sprintf("%dK", b) : sprintf("%.1fM", b / 1024) }
{ pi = $1; pt = $2; prx = $3; ptx = $4 }
END {
    dt = t - pt
    if (pi != i || dt <= 0 || rx < prx || tx < ptx) { print "↓0K ↑0K"; exit }
    printf "↓%s ↑%s\n", h((rx - prx) / dt), h((tx - ptx) / dt)
}'
