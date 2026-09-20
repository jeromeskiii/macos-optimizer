#!/bin/bash
# ============================================================
#  lag-diagnosis.sh
#  Find out WHY your Mac is lagging — and what to do about it.
#
#  Read-only. Changes nothing. Safe to run any time.
#
#  Usage:
#    bash scripts/lag-diagnosis.sh
#    bash scripts/lag-diagnosis.sh --json      # machine-readable
# ============================================================

set -uo pipefail

# ---------- colours ----------
if [ -t 1 ]; then
    BOLD=$'\033[1m'; DIM=$'\033[2m'; RED=$'\033[31m'
    GRN=$'\033[32m'; YEL=$'\033[33m'; BLU=$'\033[34m'; RST=$'\033[0m'
else
    BOLD=''; DIM=''; RED=''; GRN=''; YEL=''; BLU=''; RST=''
fi

JSON_MODE=false
[ "${1:-}" = "--json" ] && JSON_MODE=true

hr() { printf '%s\n' "────────────────────────────────────────────────────────────"; }
hdr() { echo ""; echo "${BOLD}${BLU}$1${RST}"; hr; }

# ---------- helpers ----------
page_size() {
    if [ "$(uname -m)" = "arm64" ]; then echo 16384; else echo 4096; fi
}

# pages -> MB
p2mb() { echo $(( $1 * $(page_size) / 1048576 )); }

# ---------- gather ----------
PAGE=$(page_size)
LOAD=$(sysctl -n vm.loadavg 2>/dev/null | tr -d '{}' | xargs)
CPUS=$(sysctl -n hw.ncpu 2>/dev/null)
MODEL=$(sysctl -n hw.model 2>/dev/null)
CHIP=$(sysctl -n machdep.cpu.brand_string 2>/dev/null)
MEMMB=$(( $(sysctl -n hw.memsize 2>/dev/null) / 1048576 ))
UPTIME=$(uptime | sed 's/.*up //;s/,.*//')

VS=$(vm_stat)
get_page() { echo "$VS" | grep "$1" | awk '{print $NF}' | tr -d '.'; }

FREE=$(get_page "Pages free")
ACTIVE=$(get_page "Pages active")
INACTIVE=$(get_page "Pages inactive")
WIRED=$(get_page "Pages wired")
COMPRESSED=$(get_page "Pages occupied by compressor")
PURGEABLE=$(get_page "Pages purgeable")

FREE_MB=$(p2mb "$FREE")
ACTIVE_MB=$(p2mb "$ACTIVE")
INACTIVE_MB=$(p2mb "$INACTIVE")
WIRED_MB=$(p2mb "$WIRED")
COMP_MB=$(p2mb "$COMPRESSED")

PRESSURE=$(sysctl -n kern.memorystatus_vm_pressure_level 2>/dev/null || echo 0)
SWAP_USED=$(sysctl -n vm.swapusage 2>/dev/null | sed 's/.*used = //;s/ free.*//' | xargs)

# vm_stat prints trailing dots (e.g. "255093247.") — strip them
num() { echo "$VS" | grep "^$1" | awk '{print $NF}' | tr -d '. '; }
COMPRESSIONS=$(num "Compressions")
DECOMPRESSIONS=$(num "Decompressions")
SWAPINS=$(num "Swapins")
SWAPOUTS=$(num "Swapouts")

# ---------- JSON mode ----------
if [ "$JSON_MODE" = true ]; then
    cat <<JSON
{
  "model": "$MODEL",
  "chip": "$CHIP",
  "cpu_count": $CPUS,
  "ram_mb": $MEMMB,
  "load_average": "$LOAD",
  "uptime": "$UPTIME",
  "memory": {
    "free_mb": $FREE_MB,
    "active_mb": $ACTIVE_MB,
    "inactive_mb": $INACTIVE_MB,
    "wired_mb": $WIRED_MB,
    "compressor_mb": $COMP_MB,
    "swap_used": "$SWAP_USED",
    "pressure_level": $PRESSURE,
    "compressions": $COMPRESSIONS,
    "decompressions": $DECOMPRESSIONS,
    "swapins": $SWAPINS,
    "swapouts": $SWAPOUTS
  }
}
JSON
    exit 0
fi

# ---------- report ----------
clear 2>/dev/null || true
echo ""
echo "${BOLD}  LAG DIAGNOSIS${RST}  ${DIM}$(date '+%Y-%m-%d %H:%M')${RST}"
echo "  ${DIM}$MODEL · $CHIP · ${CPUS} cores · ${MEMMB} MB RAM${RST}"
hr

# --- 1. CPU load ---
hdr "1. CPU load"
LOAD1=$(echo "$LOAD" | awk '{print $1}')
echo "  Load average: $LOAD   (${CPUS} cores)"
if [ "$CPUS" -gt 0 ]; then
    OVER=$(awk -v l="$LOAD1" -v c="$CPUS" 'BEGIN{print (l>c)?1:0}')
    if [ "$OVER" = "1" ]; then
        echo "  ${RED}✗ CPU is oversubscribed${RST} — more work than cores."
        echo "    ${DIM}Check Activity Monitor → CPU tab, sort by %CPU.${RST}"
    else
        echo "  ${GRN}✓ CPU has headroom${RST} — load is under the core count."
        echo "    ${DIM}If you still feel lag, the bottleneck is memory or disk, not CPU.${RST}"
    fi
fi

# --- 2. Memory pressure ---
hdr "2. Memory pressure"
case "$PRESSURE" in
    1) echo "  Level: ${GRN}NORMAL${RST}   ${DIM}(1)${RST}" ;;
    2) echo "  Level: ${YEL}WARNING${RST}  ${DIM}(2)${RST} — macOS is compressing/swapping." ;;
    4) echo "  Level: ${RED}CRITICAL${RST} ${DIM}(4)${RST} — system is thrashing." ;;
    *) echo "  Level: unknown ($PRESSURE)" ;;
esac
echo ""
echo "  Free:       ${FREE_MB} MB"
echo "  Active:     ${ACTIVE_MB} MB"
echo "  Inactive:   ${INACTIVE_MB} MB   ${DIM}(reclaimable)${RST}"
echo "  Wired:      ${WIRED_MB} MB   ${DIM}(kernel + framebuffer — cannot be freed)${RST}"
echo "  Compressor: ${COMP_MB} MB   ${DIM}(holding compressed data)${RST}"
echo "  Swap used:  ${SWAP_USED}"
echo ""

PCT_FREE=$(( FREE_MB * 100 / (MEMMB > 0 ? MEMMB : 1) ))
if [ "$PCT_FREE" -lt 5 ]; then
    echo "  ${RED}✗ Only ${PCT_FREE}% RAM free${RST} — this is why you feel lag."
elif [ "$PCT_FREE" -lt 15 ]; then
    echo "  ${YEL}! ${PCT_FREE}% RAM free${RST} — getting tight."
else
    echo "  ${GRN}✓ ${PCT_FREE}% RAM free${RST}"
fi

# compressor efficiency
if [ "${COMPRESSIONS:-0}" -gt 0 ] 2>/dev/null; then
    echo "  ${DIM}Compressions since boot: $COMPRESSIONS · Decompressions: $DECOMPRESSIONS${RST}"
    if [ "${COMPRESSIONS:-0}" -gt 10000000 ] 2>/dev/null; then
        echo "  ${YEL}! Heavy compression churn${RST} — memory is chronically oversubscribed."
    fi
fi
if [ "${SWAPINS:-0}" -gt 1000000 ] 2>/dev/null; then
    echo "  ${YEL}! ${SWAPINS} swapins${RST} — apps are being read back from SSD constantly."
    echo "    ${DIM}This is the classic cause of 'everything feels slow'.${RST}"
fi

# --- 3. Thermal ---
hdr "3. Thermal throttling"
THERM=$(pmset -g therm 2>/dev/null)
if echo "$THERM" | grep -q "No thermal warning level has been recorded"; then
    echo "  ${GRN}✓ No thermal throttling recorded${RST}"
else
    echo "  ${YEL}! Thermal events detected:${RST}"
    echo "$THERM" | sed 's/^/    /'
    echo "    ${DIM}CPU is being slowed to manage heat. Improve airflow.${RST}"
fi

# --- 4. Disk ---
hdr "4. Disk space & health"
DF=$(df -h / | tail -1)
AVAIL=$(echo "$DF" | awk '{print $4}')
CAP=$(echo "$DF" | awk '{print $5}' | tr -d '%')
echo "  Available: $AVAIL   (${CAP}% used)"
if [ "${CAP:-0}" -gt 90 ]; then
    echo "  ${RED}✗ Disk over 90% full${RST} — swap and caches have nowhere to go."
elif [ "${CAP:-0}" -gt 80 ]; then
    echo "  ${YEL}! Disk over 80% full${RST} — keep at least 10% free."
else
    echo "  ${GRN}✓ Disk has healthy free space${RST}"
fi

# --- 5. Disk I/O activity ---
hdr "5. Disk I/O activity"
IO=$(iostat -c 2 -w 1 2>/dev/null | tail -1)
if [ -n "$IO" ]; then
    IO_TPS=$(echo "$IO" | awk '{print $2}')
    IO_MBS=$(echo "$IO" | awk '{print $3}')
    IO_US=$(echo "$IO" | awk '{print $10}')
    IO_SY=$(echo "$IO" | awk '{print $11}')
    IO_ID=$(echo "$IO" | awk '{print $12}')
    echo "  Throughput: ${IO_MBS:-0} MB/s   (${IO_TPS:-0} transactions/sec)"
    echo "  CPU split:  user ${IO_US:-0}% · sys ${IO_SY:-0}% · idle ${IO_ID:-0}%"
    echo ""
    if [ "${IO_MBS%%.*}" -gt 100 ] 2>/dev/null; then
        echo "  ${RED}✗ Heavy disk I/O right now${RST} — this alone causes visible lag."
        echo "    ${DIM}Common causes: Spotlight indexing, iCloud/Photos sync,"
        echo "    ${DIM}a Time Machine backup, or swap thrashing from low RAM.${RST}"
    elif [ "${IO_ID:-100}" -lt 40 ] 2>/dev/null; then
        echo "  ${YEL}! CPU is more than 60% busy${RST} — something is working hard."
    else
        echo "  ${GRN}✓ Disk and CPU are mostly idle${RST}"
        echo "    ${DIM}If you still feel lag, it's memory pressure (see section 2).${RST}"
    fi
else
    echo "  ${DIM}iostat unavailable — skipping${RST}"
fi

# --- 6. Top memory consumers ---
hdr "6. Top memory consumers"
if command -v footprint >/dev/null 2>&1; then
    echo "  ${DIM}(via Apple footprint tool)${RST}"
    echo ""
    printf "  %-30s %s\n" "PROCESS" "FOOTPRINT"
    printf "  %-30s %s\n" "──────────────────────────────" "─────────"
    for app in "Safari" "Google Chrome" "Brave Browser" "Firefox" "Microsoft Edge" \
               "Arc" "Docker" "Slack" "Discord" "Spotify" "Zoom" "Notion" "Figma" \
               "Telegram" "WhatsApp" "Visual Studio Code" "Cursor" "Xcode" "Simulator" \
               "ChatGPT" "Claude" "Antigravity" "WorkBuddy AI" "Electron" \
               "Photos" "Mail" "Music" "Final Cut Pro" "Adobe Photoshop"; do
        f=$(footprint -p "$app" 2>/dev/null | grep -E "^Summary Footprint:" | sed 's/Summary Footprint: //')
        if [ -n "$f" ]; then
            printf "  %-30s %s\n" "$app" "$f"
        fi
    done
    echo ""
    echo "  ${DIM}Note: only apps you actually have running will appear.${RST}"
    echo "  ${DIM}Some Electron apps register helper processes under the generic${RST}"
    echo "  ${DIM}name 'Electron' — add those to the app's own total.${RST}"
    echo "  ${DIM}Activity Monitor shows the true per-app total: sort by Memory.${RST}"
else
    echo "  ${DIM}footprint not available — using ps${RST}"
    ps -Ao rss,comm 2>/dev/null | sort -rn | head -11 | awk 'NR>1 {printf "  %6.0f MB  %s\n", $1/1024, $2}'
fi
echo ""
echo "  ${DIM}Also check: Activity Monitor → Memory tab, sort by 'Memory' column.${RST}"

# --- 6. Power assertions ---
hdr "7. Power assertions (what's keeping the Mac awake)"
# Only look at the "Listed by owning process" block, not the summary counts
ASSERT=$(pmset -g assertions 2>/dev/null \
    | awk '/Listed by owning process:/{f=1;next} /^Kernel Assertions:/{f=0} f' \
    | grep -E "PreventUserIdleDisplaySleep|PreventUserIdleSystemSleep" \
    | grep -v "powerd")
if [ -n "$ASSERT" ]; then
    echo "$ASSERT" | sed 's/^/  /'
    echo ""
    echo "  ${YEL}! Something is holding the Mac awake.${RST}"
    echo "    ${DIM}Look for 'Caffeinated', 'Amphetamine', or similar utilities.${RST}"
    echo "    ${DIM}They block idle maintenance — quit them when not needed.${RST}"
    echo "    ${DIM}(powerd's own assertion is normal and has been filtered out.)${RST}"
else
    echo "  ${GRN}✓ No blocking assertions${RST}"
fi

# --- 7. Low Power Mode ---
hdr "8. Low Power Mode"
LPM=$(pmset -g | grep lowpowermode | awk '{print $2}')
if [ "${LPM:-0}" = "1" ]; then
    echo "  ${YEL}! Low Power Mode is ON${RST} — the CPU is throttled."
    echo "    ${DIM}Turn off: System Settings → Battery → Low Power Mode → Never${RST}"
    echo "    ${DIM}Or: sudo pmset -c lowpowermode 0${RST}"
else
    echo "  ${GRN}✓ Low Power Mode is OFF${RST} — full performance available."
fi

# --- 8. Spotlight ---
hdr "9. Spotlight indexing"
MD=$(mdutil -s / 2>/dev/null | tail -1 | sed 's/^\s*//')
echo "  $MD"
if echo "$MD" | grep -qi "disabled"; then
    echo "  ${DIM}Indexing is off — good for performance, but search won't work.${RST}"
    echo "  ${DIM}Re-enable with: sudo mdutil -i on /${RST}"
fi

# ---------- verdict ----------
echo ""
hr
echo "${BOLD}  VERDICT${RST}"
hr

FINDINGS=0

if [ "${PRESSURE:-1}" -ge 2 ]; then
    echo "  ${RED}●${RST} ${BOLD}Memory pressure is the main cause.${RST}"
    echo "    ${DIM}Your RAM is full. macOS is compressing and swapping to SSD.${RST}"
    FINDINGS=$((FINDINGS+1))
fi

if [ "${PCT_FREE:-100}" -lt 10 ]; then
    echo "  ${RED}●${RST} ${BOLD}Very little free RAM${RST} (${PCT_FREE}%)."
    FINDINGS=$((FINDINGS+1))
fi

if [ -n "$ASSERT" ]; then
    echo "  ${YEL}●${RST} ${BOLD}A keep-awake utility is running.${RST}"
    FINDINGS=$((FINDINGS+1))
fi

if [ "${LPM:-0}" = "1" ]; then
    echo "  ${YEL}●${RST} ${BOLD}Low Power Mode is throttling the CPU.${RST}"
    FINDINGS=$((FINDINGS+1))
fi

if [ "$FINDINGS" -eq 0 ]; then
    echo "  ${GRN}No obvious bottleneck found.${RST}"
    echo "  ${DIM}If lag persists, check Activity Monitor while the lag happens.${RST}"
fi

echo ""
echo "${BOLD}  WHAT TO DO${RST}"
hr
echo "  1. ${BOLD}Quit unused apps${RST} — especially Electron apps"
echo "     ${DIM}(VS Code, Slack, Discord, Chrome, Notion, Figma)${RST}"
echo "  2. ${BOLD}Quit keep-awake utilities${RST} — Caffeinated, Amphetamine"
echo "  3. ${BOLD}Turn off Low Power Mode${RST} if it's on"
echo "  4. ${BOLD}Reboot${RST} if uptime is long — clears swap and the compressor"
echo "  5. ${BOLD}Free disk space${RST} if over 90% full"
echo "  6. ${BOLD}Reduce display scaling${RST} if you run HiDPI on a 4K panel"
echo "     ${DIM}— a HiDPI framebuffer costs 300-400 MB of wired RAM${RST}"
echo ""
echo "  ${DIM}For fixes: bash install.sh${RST}"
echo ""
