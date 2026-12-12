#!/bin/sh
# mangobar battery: "<icon> <percent>% <h:mm>"
# Time is to empty while discharging, to full while charging; hidden when full/idle.
PS=${PS_DIR:-/sys/class/power_supply}
for b in "$PS"/BAT*; do [ -r "$b/capacity" ] && break; done
[ -r "$b/capacity" ] || exit 0

st=$(cat "$b/status")
cap=$(cat "$b/capacity")
if [ -r "$b/energy_now" ]; then
    now=$(cat "$b/energy_now"); full=$(cat "$b/energy_full"); rate=$(cat "$b/power_now" 2>/dev/null)
else
    now=$(cat "$b/charge_now"); full=$(cat "$b/charge_full"); rate=$(cat "$b/current_now" 2>/dev/null)
fi

awk -v st="$st" -v cap="$cap" -v now="$now" -v full="$full" -v rate="${rate:-0}" 'BEGIN {
    split("󰂎 󰁺 󰁻 󰁼 󰁽 󰁾 󰁿 󰂀 󰂁 󰂂 󰁹", ic, " ")
    icon = (st == "Charging") ? "󰂄" : ic[int(cap / 10) + 1]
    if (rate < 0) rate = -rate
    t = ""
    if (rate > 0) {
        if (st == "Discharging") m = now * 60 / rate
        else if (st == "Charging") m = (full - now) * 60 / rate
        if (m > 0) t = sprintf(" %d:%02d", int(m / 60), int(m % 60))
    }
    printf "%s %d%%%s\n", icon, cap, t
}'
