#!/bin/sh
# mangobar temps: "󰔏52° 󰢮7% 45°" = CPU temp, GPU load + GPU temp.
# Uses the NVIDIA dGPU only while it is already awake (never wakes it, so it
# doesn't hurt battery); otherwise falls back to the AMD iGPU.
SYS=${SYS_DIR:-/sys}

hwmon() {  # hwmon <name...>: print first temp1_input (°C) of a matching sensor
    for want in "$@"; do
        for h in "$SYS"/class/hwmon/hwmon*; do
            [ "$(cat "$h/name" 2>/dev/null)" = "$want" ] || continue
            [ -r "$h/temp1_input" ] && { echo $(( $(cat "$h/temp1_input") / 1000 )); return; }
        done
    done
}

cpu=$(hwmon k10temp zenpower coretemp cpu_thermal acpitz)

gpu=""
for d in "$SYS"/bus/pci/devices/*; do
    [ "$(cat "$d/vendor" 2>/dev/null)" = 0x10de ] || continue
    case $(cat "$d/class") in 0x03*) ;; *) continue ;; esac
    [ "$(cat "$d/power/runtime_status" 2>/dev/null)" = suspended ] && break
    command -v nvidia-smi >/dev/null &&
        gpu=$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu \
              --format=csv,noheader,nounits 2>/dev/null | awk -F', *' 'NR==1{printf "%s%% %s°", $1, $2}')
    break
done
if [ -z "$gpu" ]; then
    for b in "$SYS"/class/drm/card*/device/gpu_busy_percent; do
        [ -r "$b" ] && { load=$(cat "$b"); break; }
    done
    t=$(hwmon amdgpu)
    [ -n "$load$t" ] && gpu="${load:+$load% }${t:+$t°}"
fi

out="${cpu:+󰔏$cpu°}"
[ -n "$gpu" ] && out="$out${out:+ }󰢮$gpu"
echo "$out"
