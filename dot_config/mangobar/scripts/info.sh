#!/bin/sh
# mangobar click details: info.sh <cpu|mem|temps|net|battery|clock|displays>
# Shows a dunst popup; each click replaces the previous popup.
SYS=${SYS_DIR:-/sys}
NOTIFY=${NOTIFY:-notify-send}

show() {  # show <title>  (body on stdin)
    body=$(sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g')
    $NOTIFY -a mangobar -t 10000 -h string:x-dunst-stack-tag:mangobar-info "$1" "$body"
}

case $1 in
cpu)
    {
        grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ *//'
        printf 'Load:  %s\n' "$(cut -d' ' -f1-3 /proc/loadavg)"
        awk '/MHz/ { s += $4; n++; if ($4 > m) m = $4 }
             END { if (n) printf "Freq:  avg %.0f / max %.0f MHz (%d threads)\n", s/n, m, n }' /proc/cpuinfo
        echo
        ps -eo pcpu,comm --sort=-pcpu --no-headers | head -5 |
            awk '{ printf "%5.1f%%  %s\n", $1, $2 }'
    } | show " CPU"
    ;;
mem)
    {
        awk '/^MemTotal:/ {t=$2} /^MemAvailable:/ {a=$2} /^Cached:/ {c=$2}
             /^SwapTotal:/ {st=$2} /^SwapFree:/ {sf=$2}
             END { g = 1048576
                   printf "Used:  %.1f / %.1f GB\n", (t-a)/g, t/g
                   printf "Cache: %.1f GB\n", c/g
                   printf "Swap:  %.1f / %.1f GB\n", (st-sf)/g, st/g }' /proc/meminfo
        echo
        ps -eo rss,comm --sort=-rss --no-headers | head -5 |
            awk '{ printf "%6.0f MB  %s\n", $1/1024, $2 }'
    } | show "󰍛 Memory"
    ;;
temps)
    {
        for h in "$SYS"/class/hwmon/hwmon*; do
            name=$(cat "$h/name" 2>/dev/null) || continue
            for t in "$h"/temp*_input; do
                [ -r "$t" ] || continue
                label=$(cat "${t%_input}_label" 2>/dev/null || basename "${t%_input}")
                printf '%-10s %-10s %3d°C\n' "$name" "$label" $(( $(cat "$t") / 1000 ))
            done
            [ -r "$h/fan1_input" ] && printf '%-10s %-10s %4d rpm\n' "$name" fan "$(cat "$h/fan1_input")"
        done
        for d in "$SYS"/bus/pci/devices/*; do
            [ "$(cat "$d/vendor" 2>/dev/null)" = 0x10de ] || continue
            case $(cat "$d/class") in 0x03*) ;; *) continue ;; esac
            if [ "$(cat "$d/power/runtime_status" 2>/dev/null)" = suspended ]; then
                echo "nvidia     dGPU asleep"
            elif command -v nvidia-smi >/dev/null; then
                nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,power.draw,memory.used \
                    --format=csv,noheader,nounits 2>/dev/null |
                    awk -F', *' '{ printf "nvidia     %s%% %s°C %.0fW %sMiB\n", $1, $2, $3, $4 }'
            fi
            break
        done
    } | show "󰔏 Temperatures"
    ;;
net)
    {
        nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device 2>/dev/null |
            awk -F: '$3 == "connected" { printf "%s (%s): %s\n", $1, $2, $4 }'
        iface=$(awk '$2 == "00000000" { print $1; exit }' /proc/net/route)
        if [ -n "$iface" ]; then
            ip -4 -o addr show "$iface" 2>/dev/null | awk '{ print "IP:    " $4 }'
            ip route show default 2>/dev/null | awk '{ print "Gate:  " $3; exit }'
            sig=$(awk -v i="$iface:" '$1 == i { printf "%d dBm", $4 }' /proc/net/wireless 2>/dev/null)
            [ -n "$sig" ] && echo "Signal: $sig"
            awk -v i="$iface:" '$1 == i { printf "Since boot: ↓%.2f GB ↑%.2f GB\n", $2/1073741824, $10/1073741824 }' /proc/net/dev
        else
            echo "Disconnected"
        fi
    } | show "󰖩 Network"
    ;;
battery)
    for b in "$SYS"/class/power_supply/BAT*; do [ -r "$b/capacity" ] && break; done
    [ -r "$b/capacity" ] || { echo "No battery" | show "󰁹 Battery"; exit 0; }
    r() { cat "$b/$1" 2>/dev/null; }
    {
        printf 'Status: %s, %s%%\n' "$(r status)" "$(r capacity)"
        if [ -n "$(r energy_now)" ]; then
            now=$(r energy_now) full=$(r energy_full) design=$(r energy_full_design) rate=$(r power_now)
        else  # charge_* (µAh/µA): convert with voltage
            v=$(r voltage_now)
            now=$(r charge_now) full=$(r charge_full) design=$(r charge_full_design)
            rate=$(( $(r current_now) / 1000 * ${v:-0} / 1000000 ))
            now=$(( now / 1000 * v / 1000000 )) full=$(( full / 1000 * v / 1000000 )); design=$(( design / 1000 * v / 1000000 ))
        fi
        awk -v n="$now" -v f="$full" -v d="$design" -v p="${rate:-0}" 'BEGIN {
            if (p < 0) p = -p
            printf "Power:  %.1f W\n", p / 1e6
            printf "Energy: %.1f / %.1f Wh\n", n / 1e6, f / 1e6
            if (d > 0) printf "Health: %.0f%% of %.1f Wh design\n", f * 100 / d, d / 1e6 }'
        [ -n "$(r cycle_count)" ] && [ "$(r cycle_count)" != 0 ] && echo "Cycles: $(r cycle_count)"
        [ -r "$SYS/firmware/acpi/platform_profile" ] && echo "Profile: $(cat "$SYS/firmware/acpi/platform_profile")"
    } | show "󰁹 Battery"
    ;;
clock)
    { date '+%A %d %B %Y, week %V'; echo; cal -m -w 2>/dev/null || cal 2>/dev/null; } | show "󰃭 $(date +%H:%M)"
    ;;
displays)
    # Layout from wlr-randr, plus mango monitorrule lines (copied with wl-copy).
    out=$(wlr-randr 2>/dev/null)
    if [ -z "$out" ]; then
        echo "wlr-randr not found or no outputs" | show "󰍺 Displays"; exit 0
    fi
    parsed=$(printf '%s\n' "$out" | awk '
        /^[^ ]/ { if (name) emit(); name = $1; desc = $0; sub(/^[^ ]+ "?/, "", desc); sub(/ \([^)]*\)"?$/, "", desc)
                  en = "yes"; w = h = r = x = y = ""; sc = 1; next }
        /^  Enabled:/  { en = $2 }
        /current\)/    { split($1, wh, "x"); w = wh[1]; h = wh[2]; r = $3 + 0 }
        /^  Position:/ { split($2, p, ","); x = p[1]; y = p[2] }
        /^  Scale:/    { sc = $2 + 0 }
        function emit() {
            if (en != "yes") { printf "L\t%-9s off   %s\n", name, desc; return }
            printf "L\t%-9s %sx%s@%.0f at %s,%s ×%g\n\t          %s\n", name, w, h, r, x, y, sc, desc
            printf "R\tmonitorrule=name:^%s$,width:%s,height:%s,refresh:%g,x:%s,y:%s,scale:%g\n", name, w, h, r, x, y, sc
            if (x < 0 || y < 0) neg = 1
        }
        END { if (name) emit(); if (neg) print "L\t\n\t⚠ negative position: XWayland apps may misbehave" }')
    rules=$(printf '%s\n' "$parsed" | awk -F'\t' '$1 == "R" { print $2 }')
    copied=""
    [ -n "$rules" ] && command -v wl-copy >/dev/null && printf '%s\n' "$rules" | wl-copy && copied=" (copied)"
    {
        printf '%s\n' "$parsed" | awk -F'\t' '$1 != "R" { $1 = ""; sub(/^ /, ""); print }'
        echo
        echo "mango rules$copied:"
        printf '%s\n' "$rules"
    } | show "󰍺 Displays"
    ;;
*)
    echo "usage: $0 cpu|mem|temps|net|battery|clock|displays" >&2; exit 1 ;;
esac
