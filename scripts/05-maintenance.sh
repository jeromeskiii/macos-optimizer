#!/bin/bash
# ============================================================
#  05 — Maintenance: caches, logs, RAM purge
#  Safe to run anytime. Works with or without sudo.
# ============================================================

set -uo pipefail

GREEN=$'\033[32m'; YELLOW=$'\033[33m'; DIM=$'\033[2m'; RESET=$'\033[0m'
ok() { echo "  ${GREEN}✓${RESET} $1"; }
warn() { echo "  ${YELLOW}!${RESET} $1"; }

echo "  System maintenance"
echo ""

# ---------- 1. User caches ----------
echo "  ${DIM}Clearing user caches...${RESET}"
for d in \
    "$HOME/Library/Caches/com.apple.helpd" \
    "$HOME/Library/Caches/com.apple.Safari" \
    "$HOME/Library/Caches/com.apple.systempreferences" \
    "$HOME/Library/Caches/com.apple.dock" \
    "$HOME/Library/Caches/com.apple.finder" \
    "$HOME/Library/Caches/com.apple.QuickLookCaches" \
    "$HOME/Library/Caches/com.apple.nsurl.sessiond"
do
    [ -d "$d" ] && rm -rf "$d" 2>/dev/null && ok "Cleared $(basename "$d")"
done

# ---------- 2. Logs & temp ----------
rm -rf "$HOME/Library/Logs/DiagnosticReports/"* 2>/dev/null
ok "User diagnostic reports cleared"

# ---------- 3. System logs (sudo only) ----------
if [ "$EUID" -eq 0 ]; then
    rm -rf /Library/Logs/DiagnosticReports/* 2>/dev/null
    find /Library/Logs -name "*.log.*" -mtime +7 -delete 2>/dev/null
    ok "System logs cleared (7+ days)"
else
    warn "Run with sudo to clear system logs"
fi

# ---------- 4. LaunchServices rebuild ----------
LSREG="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
[ -x "$LSREG" ] && "$LSREG" -kill -r -domain local -domain system -domain user 2>/dev/null && \
    ok "LaunchServices rebuilt (faster app launching)"

# ---------- 5. RAM purge ----------
if [ "$EUID" -eq 0 ]; then
    purge 2>/dev/null && ok "Inactive memory purged"
else
    purge 2>/dev/null && ok "Inactive memory purged" || warn "Run with sudo to purge RAM"
fi

# ---------- 6. Disk ----------
echo ""
echo "  ${DIM}Disk:${RESET} $(df -h / 2>/dev/null | tail -1 | awk '{print $4}') free of $(df -h / 2>/dev/null | tail -1 | awk '{print $2}')"

echo ""
ok "Maintenance complete."
echo "  ${DIM}Tip: reboot for best results.${RESET}"
echo ""
