#!/bin/sh
# Read-only check of the PocketBook power-off logo, for comparing a model's
# firmware with the format the plugin writes (writeBMP4 in main.lua).
# Run it from KOReader's file browser (long-press > Execute shell script).
# It changes nothing; it writes what it finds to /mnt/ext1/pboff.txt.
#
# Most useful when the firmware has just converted the chosen custom image
# and the plugin has not written since: set the plugin's Power-off screen to
# Off first, then pick the custom image in the PocketBook settings.

OUT=/mnt/ext1/pboff.txt
DIR=/mnt/ext1/system/logo/offlogo

# The BMP header and the start of the palette, as hex bytes.
header() {
    od -A d -t x1 -N 128 "$1" 2>/dev/null || hexdump -C -n 128 "$1" 2>/dev/null
}

{
    echo "== date"; date

    echo "== power-off settings"
    for cfg in /mnt/ext1/system/config/global.cfg /mnt/secure/global.cfg; do
        [ -f "$cfg" ] || continue
        echo "-- $cfg"
        grep -i -e logo -e poweroff -e power_off "$cfg" 2>/dev/null
    done

    echo "== logos customiser config"
    ls -la /mnt/ext1/system/config/logos_customizer 2>&1
    for f in /mnt/ext1/system/config/logos_customizer/*; do
        [ -f "$f" ] || continue
        echo "-- $f"; cat "$f"; echo
    done

    echo "== $DIR"
    ls -la --full-time "$DIR" 2>/dev/null || ls -la "$DIR" 2>&1
    for f in "$DIR"/*; do
        [ -f "$f" ] || continue
        echo "-- $f"
        header "$f"
    done

    echo "== other power-off logo files"
    find /mnt/ext1/system /mnt/secure /var /tmp -iname '*offlogo*' 2>/dev/null

    echo "== plugin power-off lines in KOReader's log (last 20)"
    grep -i -e offlogo -e "power-off" /mnt/ext1/applications/koreader/crash.log 2>/dev/null | tail -n 20
    echo "== done"
} > "$OUT" 2>&1
