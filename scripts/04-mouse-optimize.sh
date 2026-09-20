#!/bin/bash
# ============================================================
#  04 — Mouse Optimization: make it feel like a trackpad
#
#  Uses ONLY built-in macOS settings. Installs nothing.
#  No third-party apps, no drivers, no background processes.
#
#  Usage:
#    bash scripts/04-mouse-optimize.sh
#    bash scripts/04-mouse-optimize.sh --speed 2.5   # faster scroll
#    bash scripts/04-mouse-optimize.sh --restore     # undo
# ============================================================

set -uo pipefail

GREEN=$'\033[32m'; YELLOW=$'\033[33m'; DIM=$'\033[2m'; BOLD=$'\033[1m'; RESET=$'\033[0m'
ok()   { echo "  ${GREEN}✓${RESET} $1"; }
warn() { echo "  ${YELLOW}!${RESET} $1"; }
info() { echo "  ${DIM}$1${RESET}"; }

# macOS defaults, used for --restore
DEF_MOUSE_SCALING=0.6875
DEF_SCROLL_SPEED=1.5
DEF_TRACKPAD_SCALING=2

SCROLL_SPEED=$DEF_SCROLL_SPEED
RESTORE=false

while [ $# -gt 0 ]; do
    case "$1" in
        --speed) SCROLL_SPEED="${2:-$DEF_SCROLL_SPEED}"; shift 2 ;;
        --restore) RESTORE=true; shift ;;
        -h|--help)
            echo "Usage: bash $0 [--speed N] [--restore]"
            echo "  --speed N    scroll wheel speed (default 1.5, try 1.0-3.0)"
            echo "  --restore    revert to macOS defaults"
            exit 0 ;;
        *) shift ;;
    esac
done

echo "  ${BOLD}Mouse optimization${RESET} — trackpad-like feel, ${BOLD}native only${RESET}"
echo ""

# ------------------------------------------------------------
# RESTORE MODE
# ------------------------------------------------------------
if [ "$RESTORE" = true ]; then
    info "Restoring macOS defaults..."
    echo ""
    defaults write -g com.apple.mouse.scaling -float "$DEF_MOUSE_SCALING"
    ok "Pointer acceleration: back ON ($DEF_MOUSE_SCALING)"
    defaults write -g com.apple.mouse.linear -bool true
    ok "Linear movement: true"
    defaults write -g com.apple.scrollwheel.scaling -float "$DEF_SCROLL_SPEED"
    ok "Scroll speed: $DEF_SCROLL_SPEED"
    defaults write -g com.apple.swipescrolldirection -bool true
    ok "Natural scrolling: ON"
    defaults write -g com.apple.trackpad.scaling -float "$DEF_TRACKPAD_SCALING"
    ok "Trackpad speed: $DEF_TRACKPAD_SCALING"
    echo ""
    info "Log out and back in for pointer changes to apply."
    echo ""
    exit 0
fi

# ------------------------------------------------------------
# 1. DISABLE POINTER ACCELERATION
#
#    This is THE reason external mice feel "wrong" on macOS.
#    By default the pointer speeds up the faster you move the
#    mouse — great for trackpads, disorienting for a mouse.
#
#    Setting -1 removes the acceleration curve entirely, so
#    the pointer moves 1:1 with your hand. This is what makes
#    it feel predictable and direct.
# ------------------------------------------------------------
defaults write -g com.apple.mouse.scaling -float -1
ok "Pointer acceleration: ${BOLD}OFF${RESET} — pointer moves 1:1 with your hand"

# ------------------------------------------------------------
# 2. LINEAR POINTER MOVEMENT
#    Reinforces the raw 1:1 mapping above.
# ------------------------------------------------------------
defaults write -g com.apple.mouse.linear -bool true
ok "Linear pointer movement: ON"

# ------------------------------------------------------------
# 3. SCROLL WHEEL SPEED
#    How far one wheel notch scrolls. macOS default is ~1.0.
# ------------------------------------------------------------
defaults write -g com.apple.scrollwheel.scaling -float "$SCROLL_SPEED"
ok "Scroll wheel speed: $SCROLL_SPEED"

# ------------------------------------------------------------
# 4. NATURAL SCROLLING
#    Content follows your fingers — same as the trackpad.
# ------------------------------------------------------------
defaults write -g com.apple.swipescrolldirection -bool true
ok "Natural scrolling: ON"

# ------------------------------------------------------------
# 5. TRACKPAD (left at a comfortable value)
# ------------------------------------------------------------
defaults write -g com.apple.trackpad.scaling -float "$DEF_TRACKPAD_SCALING"
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true 2>/dev/null
defaults write com.apple.AppleMultitouchTrackpad Dragging -bool true 2>/dev/null
defaults write com.apple.AppleMultitouchTrackpad TrackpadScroll -bool true 2>/dev/null
defaults write com.apple.AppleMultitouchTrackpad TrackpadHorizScroll -bool true 2>/dev/null
ok "Trackpad: tap-to-click, drag, scroll enabled"

killall SystemUIServer 2>/dev/null

echo ""
echo "  ${BOLD}${YELLOW}ONE STEP LEFT — log out to apply${RESET}"
echo ""
info "Pointer acceleration is read at login. To activate it:"
info "  • Apple menu → Log Out → log back in, or"
info "  • System Settings → Mouse → nudge the Tracking"
info "    speed slider, then move it back"
echo ""
echo "  ${DIM}What you get:${RESET}"
echo "  ${DIM}  ✓ Predictable 1:1 pointer — no acceleration curve${RESET}"
echo "  ${DIM}  ✓ Natural scroll direction, matching the trackpad${RESET}"
echo "  ${DIM}  ✓ Tuned scroll wheel speed${RESET}"
echo ""
echo "  ${DIM}What native macOS cannot do:${RESET}"
echo "  ${DIM}  ✗ Inertial (momentum) scrolling on a wheel mouse${RESET}"
echo "  ${DIM}    — that needs a third-party driver. Everything${RESET}"
echo "  ${DIM}    else above is handled natively, with nothing${RESET}"
echo "  ${DIM}    installed and no background processes.${RESET}"
echo ""
echo "  ${DIM}Adjust scroll speed later: bash $0 --speed 2.5${RESET}"
echo "  ${DIM}Revert everything:         bash $0 --restore${RESET}"
echo ""
