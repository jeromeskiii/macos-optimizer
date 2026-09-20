#!/bin/bash
# ============================================================
#  health-check.sh — full system report
# ============================================================

set -uo pipefail

G=$'\033[32m'; Y=$'\033[33m'; R=$'\033[31m'; D=$'\033[2m'; B=$'\033[1m'; C=$'\033[36m'; N=$'\033[0m'
if [ "$(uname -m)" = "arm64" ]; then PAGE=16384; else PAGE=4096; fi

sec() { echo ""; echo "${B}${C}$1${N}"; echo "${D}──────────────────────────────────────────────${N}"; }
row() { printf "  %-14s %s\n" "$1" "$2"; }
tick() { [ "$1" = "1" ] && echo "${G}✓${N}" || echo "${R}✗${N}"; }

echo ""
echo "${B}${C}  macOS Optimizer — Health Report${N}"

# ---- System ----
sec "SYSTEM"
row "macOS:"  "$(sw_vers -productVersion 2>/dev/null) ($(sw_vers -buildVersion 2>/dev/null))"
row "Chip:"   "$(sysctl -n mach.cpu.brand_string 2>/dev/null || echo 'Apple Silicon')"
row "Cores:"  "$(sysctl -n hw.ncpu 2>/dev/null)"
row "Memory:" "$(( $(sysctl -n hw.memsize 2>/dev/null || echo 8589934592) / 1073741824 )) GB"
row "Uptime:" "$(uptime 2>/dev/null | sed 's/.*up //;s/,.*//')"

# ---- Disk ----
sec "DISK"
DF=$(df -h / 2>/dev/null | tail -1)
row "Free:"  "$(echo "$DF" | awk '{print $4}') of $(echo "$DF" | awk '{print $2}') ($(echo "$DF" | awk '{print $5}') used)"

# ---- Memory ----
sec "MEMORY"
read -r F I A W <<< "$(vm_stat 2>/dev/null | awk -v ps=$PAGE '
    /Pages free/{f=$3} /Pages inactive/{i=$3} /Pages active/{a=$3} /Pages wired/{w=$4}
    END{gsub(/\./,"",f);gsub(/\./,"",i);gsub(/\./,"",a);gsub(/\./,"",w);
        printf "%.0f %.0f %.0f %.0f", f*ps/1048576,i*ps/1048576,a*ps/1048576,w*ps/1048576}')"
row "Free:"     "${F} MB"
row "Inactive:" "${I} MB (reclaimable)"
row "Active:"   "${A} MB"
row "Wired:"    "${W} MB"
row "Swap:"     "$(sysctl -n vm.swapusage 2>/dev/null | grep -oE 'used = [0-9.]+M' | awk '{print $3}')"
P=$(sysctl -n kern.memorystatus_vm_pressure_level 2>/dev/null)
case "$P" in 1) PT="${G}NORMAL${N}";; 2) PT="${Y}WARNING${N}";; 4) PT="${R}CRITICAL${N}";; *) PT="?";; esac
row "Pressure:" "$PT"

# ---- Battery ----
sec "BATTERY"
row "Charge:" "$(pmset -g batt 2>/dev/null | grep -oE '[0-9]+%' | head -1)"
row "Power:"  "$(pmset -g batt 2>/dev/null | grep -oE 'AC Power|Battery Power' | head -1)"
row "Cycles:" "$(system_profiler SPPowerDataType 2>/dev/null | grep 'Cycle Count' | awk '{print $3}')"
row "Health:" "$(system_profiler SPPowerDataType 2>/dev/null | grep 'Condition' | awk '{print $2}')"

# ---- Display ----
sec "DISPLAY"
system_profiler SPDisplaysDataType 2>/dev/null | grep -E "Resolution:|UI Looks like|Main Display" | sed 's/^ */  /'

# ---- Power ----
sec "POWER MODE"
LP=$(pmset -g 2>/dev/null | grep lowpowermode | awk '{print $2}')
if [ "$LP" = "0" ]; then row "Low Power:" "${G}OFF — full performance${N}"
else row "Low Power:" "${Y}ON — throttled${N}"; fi

# ---- Optimization status ----
sec "OPTIMIZATION STATUS"
printf "  %s Reduce Motion        %s\n" "$(tick "$(defaults read com.apple.universalaccess reduceMotion 2>/dev/null || echo 0)")" ""
printf "  %s Reduce Transparency  %s\n" "$(tick "$(defaults read com.apple.universalaccess reduceTransparency 2>/dev/null || echo 0)")" ""
printf "  %s Keyboard repeat      %s\n" "$([ "$(defaults read NSGlobalDomain KeyRepeat 2>/dev/null || echo 6)" -le 2 ] && echo 1 || echo 0)" ""
printf "  %s Crash dialog off     %s\n" "$([ "$(defaults read com.apple.CrashReporter DialogType 2>/dev/null || echo prompt)" = "none" ] && echo 1 || echo 0)" ""
printf "  %s Auto-update off      %s\n" "$(tick "$([ "$(defaults read com.apple.SoftwareUpdate AutomaticCheckEnabled 2>/dev/null || echo 1)" = "0" ] && echo 1 || echo 0)")" ""
printf "  %s Mouse accel off       %s\n" "$([ "$(defaults read -g com.apple.mouse.scaling 2>/dev/null || echo 0)" = "-1" ] && echo 1 || echo 0)" ""
printf "  %s Natural scrolling     %s\n" "$(tick "$(defaults read -g com.apple.swipescrolldirection 2>/dev/null || echo 1)")" ""

echo ""
echo "${D}  Re-run any script from scripts/ to fix ✗ items.${N}"
echo ""
