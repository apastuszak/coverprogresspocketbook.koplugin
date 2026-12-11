#!/bin/sh
# Read-only check for a PocketBook model the plugin has not been tried on.
# Run it from KOReader's file browser (long-press > Execute shell script).
# It changes nothing; it writes what it finds to /mnt/ext1/pbcheck.txt.
#
# Answers, in one run:
# 1. Which model and firmware this is, and which theme is active. The plugin
#    writes the Line theme's lock image; another theme would ignore it.
# 2. Whether the plugin's files were written, and their sizes.
# 3. The logo settings, for the startup and power-off screens.
# 4. The plugin's lines from KOReader's log, and its own crash log.
# 5. Which firmware files name the lock image, and what other lock or sleep
#    image names taskmgr.app and the theme mention, in case this firmware
#    uses others. This part is slow and runs last; it may take a few minutes.

OUT=/mnt/ext1/pbcheck.txt
KO=/mnt/ext1/applications/koreader

# grep -a may be missing from the device's busybox; fall back without it.
strs() {
    grep -a -o "$1" "$2" 2>/dev/null || grep -o "$1" "$2" 2>/dev/null
}

{
    echo "== date"; date
    echo "== uname"; uname -a 2>&1
    echo "== cpu"; grep -i -e hardware -e "model name" -e "cpu part" /proc/cpuinfo 2>/dev/null | sort -u
    echo "== firmware version files"
    for f in /ebrmain/version.txt /ebrmain/config/version.txt /mnt/secure/version.txt; do
        [ -f "$f" ] && { echo "-- $f"; head -n 5 "$f"; }
    done
    ls /ebrmain 2>&1

    echo "== theme and logo settings"
    for cfg in /mnt/ext1/system/config/global.cfg /mnt/secure/global.cfg /ebrmain/config/global.cfg; do
        [ -f "$cfg" ] || continue
        echo "-- $cfg"
        grep -i -e theme -e logo -e cover -e sleep -e lock -e poweroff -e power_off "$cfg" 2>/dev/null
    done
    echo "-- logos.json"
    cat /mnt/ext1/system/config/logos_customizer/logos.json 2>&1

    echo "== themes"
    ls -la /ebrmain/themes 2>&1
    ls -la /ebrmain/cramfs/themes 2>&1
    echo "== /mnt/ext1/system/resources"
    ls -la /mnt/ext1/system/resources 2>&1
    for d in /mnt/ext1/system/resources/*; do
        [ -d "$d" ] || continue
        echo "-- $d"; ls -la "$d" 2>&1
    done
    echo "== /mnt/ext1/system/logo and offlogo"
    ls -la /mnt/ext1/system/logo /mnt/ext1/system/logo/offlogo 2>&1

    echo "== plugin installed"
    ls -la "$KO/plugins" 2>&1 | grep -i -e cover -e "^total"
    echo "== plugin settings"
    grep -i coverprogress "$KO/settings.reader.lua" 2>&1

    echo "== plugin lines in KOReader's log (last 60)"
    grep -i -e CoverProgress -e coverprogress "$KO/crash.log" 2>/dev/null | tail -n 60
    echo "== coverprogress_crash.log (last 40)"
    tail -n 40 "$KO/coverprogress_crash.log" 2>&1
    tail -n 40 "$KO/settings/coverprogress_crash.log" 2>/dev/null

    # Last, because it reads every firmware file and can be slow. Each folder
    # is logged as it starts, so a run cut short still shows how far it got.
    echo "== lock and sleep image names in the Line theme"
    strs '[[:print:]]*\(lock\|sleep\|standby\)[[:print:]]*' /ebrmain/themes/Line.pbt | sort -u | head -n 60
    echo "== lock and sleep image names in taskmgr.app"
    for f in /ebrmain/cramfs/bin/taskmgr.app /ebrmain/bin/taskmgr.app; do
        [ -f "$f" ] || continue
        echo "-- $f"
        strs '[[:print:]]*\(lock\|sleep\|standby\|\.bmp\)[[:print:]]*' "$f" | sort -u | head -n 60
    done
    echo "== running processes"
    ps w 2>/dev/null || ps 2>&1

    echo "== firmware files naming taskmgr_lock_background"
    for d in /ebrmain/cramfs/bin /ebrmain/bin /ebrmain/pocketbook /ebrmain/libexec \
             /ebrmain/sbin /ebrmain/usr /ebrmain/applications /ebrmain/qml \
             /ebrmain/lib /ebrmain/cramfs/lib /ebrmain/lib32; do
        [ -d "$d" ] || continue
        echo "-- scanning $d ($(date +%T))"
        find "$d" -type f 2>/dev/null | while read -r f; do
            grep -q -e taskmgr_lock_background -e lock_background "$f" 2>/dev/null && echo "$f"
        done
    done
    echo "== done ($(date +%T))"
} > "$OUT" 2>&1
