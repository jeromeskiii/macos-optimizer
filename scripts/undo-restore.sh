#!/bin/bash
# ============================================================
#  undo-restore.sh — revert everything to macOS defaults
# ============================================================

set -uo pipefail

G=$'\033[32m'; Y=$'\033[33m'; D=$'\033[2m'; B=$'\033[1m'; N=$'\033[0m'
ok() { echo "  ${G}✓${N} $1"; }
warn() { echo "  ${Y}!${N} $1"; }

echo ""
echo "${B}  Undo / Restore to macOS Defaults${N}"
echo ""
echo "  This reverts all changes made by macOS Optimizer."
echo ""
read -r -p "  Type 'yes' to continue: " C
[ "$C" != "yes" ] && echo "  Cancelled." && exit 0
echo ""

# ---------- System / UI ----------
for k in \
    "com.apple.universalaccess reduceMotion" \
    "com.apple.universalaccess reduceTransparency" \
    "NSGlobalDomain NSAutomaticWindowAnimationsEnabled" \
    "NSGlobalDomain NSWindowResizeTime" \
    "NSGlobalDomain InitialKeyRepeat" \
    "NSGlobalDomain KeyRepeat" \
    "com.apple.dock autohide-delay" \
    "com.apple.dock autohide-time-modifier" \
    "com.apple.dock launchanim" \
    "com.apple.dock mineffect" \
    "com.apple.dock minimize-to-application" \
    "com.apple.dock show-recents" \
    "com.apple.dock magnification" \
    "com.apple.finder DisableAllAnimations" \
    "com.apple.finder FinderSpawnTabScrollAnimation" \
    "com.apple.finder AnimateInfoPanes" \
    "com.apple.finder AnimateSnapToGrid" \
    "com.apple.finder _FXSortFoldersFirst" \
    "com.apple.finder FXPreferredViewStyle" \
    "com.apple.dashboard mcx-disabled" \
    "com.apple.frameworks.diskimages skip-verify" \
    "com.apple.frameworks.diskimages skip-verify-remote" \
    "com.apple.menuextra.battery ShowPercent" \
    "com.apple.screencapture disable-shadow" \
    "NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled" \
    "NSGlobalDomain NSDocumentSaveNewDocumentsToCloud" \
    "com.apple.CrashReporter DialogType" \
    "com.apple.SoftwareUpdate AutomaticCheckEnabled" \
    "com.apple.SoftwareUpdate AutomaticDownload"
do
    domain="${k%% *}"; key="${k#* }"
    defaults delete "$domain" "$key" 2>/dev/null
done
ok "System & UI defaults restored"

# ---------- Mouse / trackpad ----------
for k in \
    "-g com.apple.mouse.scaling" \
    "-g com.apple.mouse.linear" \
    "-g com.apple.scrollwheel.scaling" \
    "-g com.apple.swipescrolldirection" \
    "-g com.apple.trackpad.scaling" \
    "com.apple.AppleMultitouchTrackpad Clicking" \
    "com.apple.AppleMultitouchTrackpad Dragging" \
    "com.apple.AppleMultitouchTrackpad TrackpadScroll" \
    "com.apple.AppleMultitouchTrackpad TrackpadHorizScroll"
do
    domain="${k%% *}"; key="${k#* }"
    defaults delete "$domain" "$key" 2>/dev/null
done
ok "Mouse & trackpad restored"

# ---------- Remove agents ----------
UID_N=$(id -u)
for a in \
    com.linearmouse.autostart \
    com.user.weekly-maintenance \
    com.user.display-autosetup \
    com.user.memory-watchdog \
    com.ramguardian \
    com.workbuddy.ram-guardian
do
    P="$HOME/Library/LaunchAgents/$a.plist"
    if [ -f "$P" ]; then
        launchctl bootout "gui/$UID_N/$a" 2>/dev/null
        launchctl unload "$P" 2>/dev/null
        rm -f "$P"
        ok "Removed agent: $a"
    fi
done

# Watcher scripts written by ram-cleaner tools (MED-05)
for w in \
    "$HOME/Desktop/SystemOptimize/ram_guardian_watch.sh" \
    "$HOME/.workbuddy-ai/ram-guardian"
do
    if [ -e "$w" ]; then
        rm -rf "$w" 2>/dev/null && ok "Removed ram-guardian path: $w"
    fi
done

# ---------- Legacy cleanup: LinearMouse ----------
# Earlier versions of this toolkit installed LinearMouse. Mouse
# optimization is now 100% native, so clean up any leftover install.
if [ -d "$HOME/Applications/LinearMouse.app" ] || [ -d "$HOME/.linearmouse" ]; then
    pkill -x LinearMouse 2>/dev/null
    rm -rf "$HOME/Applications/LinearMouse.app" "$HOME/.linearmouse" 2>/dev/null
    ok "Legacy LinearMouse install removed (no longer needed)"
fi

# ---------- Restart ----------
killall Dock 2>/dev/null
killall Finder 2>/dev/null
killall SystemUIServer 2>/dev/null
ok "Services restarted"

echo ""
echo "${B}  Restore complete (user level)${N}"
echo ""
echo "  ${D}System-level changes still need sudo to revert:${N}"
echo "    sudo defaults write /Library/Preferences/com.apple.SubmitDiagInfo AutoSubmit -bool true"
echo "    sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticCheckEnabled -bool true"
echo "    sudo pmset -c lowpowermode 1        # restore Low Power Mode"
echo "    sudo launchctl load -w /System/Library/LaunchDaemons/com.apple.analyticsd.plist"
echo ""
echo "  Reboot to fully apply."
echo ""
