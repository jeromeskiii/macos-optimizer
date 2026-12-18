#!/bin/bash
# ============================================================
#  02 — Privacy: Disable Apple Tracking & Telemetry
#  Requires sudo (system-level preferences).
#  Fully reversible (see undo-restore.sh).
# ============================================================

set -uo pipefail

if [ "$EUID" -ne 0 ]; then
    echo "  This script needs sudo. Run:"
    echo "      sudo bash $0"
    exit 1
fi

GREEN=$'\033[32m'; YELLOW=$'\033[33m'; DIM=$'\033[2m'; RESET=$'\033[0m'
ok() { echo "  ${GREEN}✓${RESET} $1"; }
warn() { echo "  ${YELLOW}!${RESET} $1"; }

echo "  Disabling Apple tracking & telemetry..."
echo ""

# --- 1. Diagnostic report submission ---
defaults write /Library/Preferences/com.apple.SubmitDiagInfo AutoSubmit -bool false 2>/dev/null
defaults write /Library/Preferences/com.apple.SubmitDiagInfo AutoSubmitValue -bool false 2>/dev/null
defaults write /Library/Preferences/com.apple.SubmitDiagInfo ThirdPartyData -bool false 2>/dev/null
ok "Diagnostic submission: OFF"

# --- 2. Analytics ---
defaults write /Library/Preferences/com.apple.analytics DNDAnalyticsDataSubmitted -bool false 2>/dev/null
defaults write /Library/Preferences/com.apple.analytics DNDImpressionDataSubmitted -bool false 2>/dev/null
defaults write /Library/Preferences/com.apple.analytics DNDAppRatingPromotion -bool false 2>/dev/null
ok "Analytics data submission: OFF"

# --- 3. Crash reporter dialogs ---
defaults write /Library/Preferences/com.apple.CrashReporter DialogType -string "none" 2>/dev/null
sudo -u "${SUDO_USER:-$USER}" defaults write com.apple.CrashReporter DialogType -string "none" 2>/dev/null
ok "Crash reporter dialogs: OFF (still logs locally)"

# --- 4. Unload telemetry daemons (may fail under SIP — report honestly) ---
for d in \
    /System/Library/LaunchDaemons/com.apple.analyticsd.plist \
    /System/Library/LaunchDaemons/com.apple.diagnosticd.plist
do
    base=$(basename "$d")
    if [ ! -f "$d" ]; then
        warn "Skip unload (missing): $base"
        continue
    fi
    unload_err=$(launchctl unload -w "$d" 2>&1)
    unload_rc=$?
    if [ "$unload_rc" -eq 0 ]; then
        ok "Unloaded: $base"
    else
        warn "Could not unload $base (rc=$unload_rc) — prefs above still apply; SIP/OS may block this"
        [ -n "$unload_err" ] && echo "      ${DIM}${unload_err}${RESET}"
    fi
done

# --- 5. Software update background activity ---
defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticCheckEnabled -bool false 2>/dev/null
defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticDownload -bool false 2>/dev/null
defaults write /Library/Preferences/com.apple.SoftwareUpdate CriticalUpdateInstall -bool false 2>/dev/null
ok "Background auto-update checks: OFF"

# --- 6. User-level mirror ---
U="${SUDO_USER:-$USER}"
sudo -u "$U" defaults write com.apple.SoftwareUpdate AutomaticCheckEnabled -bool false 2>/dev/null
sudo -u "$U" defaults write com.apple.SoftwareUpdate AutomaticDownload -bool false 2>/dev/null
ok "User-level update checks: OFF"

echo ""
warn "macOS may re-enable some services after a system update."
warn "Re-run this script after major updates."
echo ""
echo "  ${DIM}Verify in: System Settings > Privacy & Security > Analytics & Improvements${RESET}"
echo ""
