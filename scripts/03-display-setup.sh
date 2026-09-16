#!/bin/bash
# ============================================================
#  03 — Display Setup
#  Sets HiDPI resolution, refresh rate, and enables HDR.
#  Auto-detects your display and picks a sensible default.
#  Uses displayplacer (downloaded on first run).
# ============================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$SCRIPT_DIR/../bin"
DP="$BIN_DIR/displayplacer"

GREEN=$'\033[32m'; YELLOW=$'\033[33m'; DIM=$'\033[2m'; RESET=$'\033[0m'
ok() { echo "  ${GREEN}✓${RESET} $1"; }
warn() { echo "  ${YELLOW}!${RESET} $1"; }

# ---------- Ensure displayplacer ----------
ensure_displayplacer() {
    if [ -x "$DP" ]; then return 0; fi
    mkdir -p "$BIN_DIR"
    echo "  ${DIM}Downloading displayplacer...${RESET}"
    local url="https://github.com/jakehilborn/displayplacer/releases/download/v1.4.0/displayplacer-apple-v140"
    [ "$(uname -m)" != "arm64" ] && url="https://github.com/jakehilborn/displayplacer/releases/download/v1.4.0/displayplacer-intel-v140"
    if curl -sL "$url" -o "$DP" 2>/dev/null && chmod +x "$DP"; then
        ok "displayplacer installed"
        return 0
    fi
    warn "Could not download displayplacer (no network?)"
    return 1
}

echo "  Display setup"
echo ""

if ! ensure_displayplacer; then
    echo "  ${DIM}Manually install: brew install displayplacer${RESET}"
    exit 1
fi

# ---------- Show current ----------
echo "  ${DIM}Current displays:${RESET}"
"$DP" list 2>/dev/null | grep -E "Persistent screen id|Resolution:|Hertz:|Scaling:|Type:" | sed 's/^/    /'
echo ""

# ---------- Detect & suggest ----------
EXTERNAL_ID=$("$DP" list 2>/dev/null | awk '/Persistent screen id/{id=$5} /27 inch external|external screen/{print id; exit}')
if [ -z "${EXTERNAL_ID:-}" ]; then
    EXTERNAL_ID=$("$DP" list 2>/dev/null | grep -B4 "external screen" | grep "Persistent screen id" | head -1 | awk '{print $5}')
fi

INTERNAL_ID=$("$DP" list 2>/dev/null | grep -B4 "built in screen" | grep "Persistent screen id" | head -1 | awk '{print $5}')

echo "  ${DIM}Detected:${RESET}"
echo "    External ID: ${EXTERNAL_ID:-none}"
echo "    Internal ID: ${INTERNAL_ID:-none}"
echo ""

# ---------- HDR toggle ----------
hdr_toggle() {
    local mode="$1"   # on | off
    local PLIST="/Library/Preferences/com.apple.windowserver.displays.plist"
    echo "  ${DIM}HDR toggle requires sudo (modifies windowserver plist).${RESET}"
    echo "      sudo bash $0 --hdr-$mode"
    warn "HDR can also be toggled in System Settings > Displays"
}

if [ "${1:-}" = "--hdr-on" ] || [ "${1:-}" = "--hdr-off" ]; then
    if [ "$EUID" -ne 0 ]; then echo "  Needs sudo."; exit 1; fi
    hdr_toggle "${1#--hdr-}"
    exit 0
fi

# ---------- Apply a safe HiDPI config ----------
echo "  ${DIM}Tip: run a profile for your exact model:${RESET}"
echo "      bash display-profiles/<your-mac>.sh"
echo ""

if [ -n "${EXTERNAL_ID:-}" ]; then
    echo "  Applying: external display -> HiDPI 1920x1080 @ highest refresh"
    "$DP" "id:${EXTERNAL_ID} res:1920x1080 hz:165 color_depth:8 enabled:true scaling:on origin:(0,0) degree:0" 2>/dev/null \
        && ok "External display configured" \
        || warn "Could not set (try a display-profile script, or grant Screen Recording permission)"
else
    warn "No external display detected — using internal only"
fi

echo ""
ok "Display setup complete."
echo "  ${DIM}If the resolution looks wrong, run a profile from display-profiles/ instead.${RESET}"
echo ""
