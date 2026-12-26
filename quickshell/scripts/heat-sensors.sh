#!/bin/sh
# Finds the processor's own heat sensor and a fan (the first thermal zone is often a fixed dummy: INT3400 says 20 C).
#   heat-sensors.sh          prints "<temperature file>|<fan file>|<fan's top speed>" (empty when missing)
#   heat-sensors.sh --temp   prints the processor's temperature in thousandths of a degree
# HWMON and THERMAL replace the /sys folders in tests.
hw="${HWMON:-/sys/class/hwmon}"; tz="${THERMAL:-/sys/class/thermal}"
temp=""
for want in "Package id 0" Tdie Tctl; do
    for l in "$hw"/hwmon*/temp*_label; do
        [ -r "$l" ] && [ "$(cat "$l")" = "$want" ] && [ -r "${l%_label}_input" ] && { temp="${l%_label}_input"; break 2; }
    done
done
if [ -z "$temp" ]; then
    for want in x86_pkg_temp TCPU cpu-thermal cpu_thermal; do
        for z in "$tz"/thermal_zone*; do
            [ -r "$z/type" ] && [ "$(cat "$z/type")" = "$want" ] && [ -r "$z/temp" ] && { temp="$z/temp"; break 2; }
        done
    done
fi
if [ "$1" = "--temp" ]; then [ -n "$temp" ] && cat "$temp"; exit 0; fi
fan=""; max=""
for f in "$hw"/hwmon*/fan1_input; do
    [ -r "$f" ] || continue
    [ -n "$fan" ] || fan="$f"
    m="${f%_input}_max"; [ -r "$m" ] && { fan="$f"; max="$(cat "$m")"; break; }
done
echo "$temp|$fan|$max"
