#!/bin/sh
# mangobar memory: used RAM in GB (MemTotal - MemAvailable), e.g. "5.2G"
awk '/^MemTotal:/ { t = $2 } /^MemAvailable:/ { a = $2 }
     END { printf "%.1fG\n", (t - a) / 1048576 }' /proc/meminfo
