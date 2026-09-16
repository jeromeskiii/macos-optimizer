#!/bin/bash
# ============================================================
#  06 — Memory Boost
#  Frees RAM on demand with a before/after report.
#  Also lowers baseline footprint. Ideal for 8 GB Macs.
# ============================================================

set -uo pipefail

GREEN=$'\033[32m'; YELLOW=$'\033[33m'; RED=$'\033[31m'; DIM=$'\033[2m'; BOLD=$'\033[1m'; RESET=$'\033[0m'

# Page size differs by arch
if [ "$(uname -m)" = "arm64" ]; then PAGE=16384; else PAGE=4096; fi

mem_mb() {
    vm_stat 2>/dev/null | awk -v ps=$PAGE '
        /Pages free/     {f=$3} /Pages inactive/ {i=$3}
        /Pages active/   {a=$3} /Pages wired/    {w=$4}
        END { gsub(/\./,"",f); gsub(/\./,"",i); gsub(/\./,"",a); gsub(/\./,"",w);
              printf "%.0f %.0f %.0f %.0f", f*ps/1048576, i*ps/1048576, a*ps/1048576, w*ps/1048576 }'
}
swap_used() { sysctl -n vm.swapusage 2>/dev/null | grep -oE "used = [0-9.]+M" | awk '{print $3}'; }
pressure() {
    case "$(sysctl -n kern.memorystatus_vm_pressure_level 2>/dev/null)" in
        1) echo "NORMAL";; 2) echo "WARNING";; 4) echo "CRITICAL";; *) echo "UNKNOWN";;
    esac
}

read -r F0 I0 A0 W0 <<< "$(mem_mb)"
S0=$(swap_used); P0=$(pressure)

echo "  ${BOLD}Memory Boost${RESET}"
echo ""
echo "  ${DIM}BEFORE${RESET}"
printf "    Free: %6s MB   Inactive: %6s MB   Active: %6s MB   Wired: %6s MB\n" "$F0" "$I0" "$A0" "$W0"
printf "    Swap used: %s   Pressure: %s\n" "$S0" "$P0"
echo ""

echo "  ${DIM}Working...${RESET}"
if purge 2>/dev/null; then echo "  ${GREEN}✓${RESET} Purged inactive memory"
else echo "  ${YELLOW}!${RESET} Purge needs sudo — partial effect only"; fi

dscacheutil -flushcache 2>/dev/null && echo "  ${GREEN}✓${RESET} Flushed DNS cache"
rm -rf "$HOME/Library/Caches/com.apple.QuickLookCaches"/* 2>/dev/null
rm -rf "$HOME/Library/Caches/com.apple.nsurl.sessiond"/* 2>/dev/null
echo "  ${GREEN}✓${RESET} Cleared QuickLook & URL caches"

# Lower baseline footprint
defaults write com.apple.dock show-recents -bool false 2>/dev/null
defaults write com.apple.dock magnification -bool false 2>/dev/null
echo "  ${GREEN}✓${RESET} Reduced Dock memory"

sleep 2
read -r F1 I1 A1 W1 <<< "$(mem_mb)"
S1=$(swap_used); P1=$(pressure)

echo ""
echo "  ${DIM}AFTER${RESET}"
printf "    Free: %6s MB   Inactive: %6s MB   Active: %6s MB   Wired: %6s MB\n" "$F1" "$I1" "$A1" "$W1"
printf "    Swap used: %s   Pressure: %s\n" "$S1" "$P1"
echo ""

DELTA=$((F1 - F0))
echo "  ${BOLD}RESULT${RESET}"
if [ "$DELTA" -gt 0 ]; then
    echo "  ${GREEN}➜ Recovered ~${DELTA} MB${RESET}"
else
    echo "  ${YELLOW}➜ Changed by ${DELTA} MB (apps still allocating)${RESET}"
fi
case "$P1" in
    NORMAL)   echo "  ${GREEN}➜ Pressure: NORMAL${RESET}" ;;
    WARNING)  echo "  ${YELLOW}➜ Pressure: WARNING — quit heavy apps${RESET}" ;;
    CRITICAL) echo "  ${RED}➜ Pressure: CRITICAL — close apps now${RESET}" ;;
esac

echo ""
echo "  ${DIM}Biggest wins on 8 GB:${RESET}"
echo "    ${DIM}• Quit Android emulators / Docker when idle${RESET}"
echo "    ${DIM}• Keep ONE browser open${RESET}"
echo "    ${DIM}• Enable Memory Saver in Chrome/Brave${RESET}"
echo "    ${DIM}• Run with sudo for full purge:  sudo bash $0${RESET}"
echo ""
