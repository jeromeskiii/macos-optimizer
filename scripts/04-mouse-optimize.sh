#!/bin/bash
# ============================================================
#  04 — Mouse Optimization: make it feel like a trackpad
#  Installs LinearMouse and configures acceleration-free,
#  smooth-scrolling pointer behaviour.
# ============================================================

set -uo pipefail

GREEN=$'\033[32m'; YELLOW=$'\033[33m'; DIM=$'\033[2m'; BOLD=$'\033[1m'; RESET=$'\033[0m'
ok() { echo "  ${GREEN}✓${RESET} $1"; }
warn() { echo "  ${YELLOW}!${RESET} $1"; }

APP_DIR="$HOME/Applications"
LM="$APP_DIR/LinearMouse.app"
CFG_DIR="$HOME/.linearmouse"
CFG="$CFG_DIR/linearmouse.json"

echo "  Mouse optimization — trackpad-like feel"
echo ""

# ---------- 1. Install LinearMouse if missing ----------
if [ ! -d "$LM" ]; then
    echo "  ${DIM}Downloading LinearMouse...${RESET}"
    TMP=$(mktemp -d)
    URL="https://github.com/linearmouse/linearmouse/releases/download/v0.11.4/LinearMouse.dmg"
    if curl -sL "$URL" -o "$TMP/lm.dmg" 2>/dev/null; then
        hdiutil attach "$TMP/lm.dmg" -nobrowse -quiet 2>/dev/null
        mkdir -p "$APP_DIR"
        cp -R "/Volumes/LinearMouse/LinearMouse.app" "$APP_DIR/" 2>/dev/null
        hdiutil detach "/Volumes/LinearMouse" -quiet 2>/dev/null
        rm -rf "$TMP"
        if [ -d "$LM" ]; then
            ok "LinearMouse installed to ~/Applications"
        else
            warn "Install failed — download manually from https://linearmouse.app"
        fi
    else
        rm -rf "$TMP"
        warn "Download failed — get it from https://linearmouse.app"
    fi
else
    ok "LinearMouse already installed"
fi

# ---------- 2. Write config ----------
mkdir -p "$CFG_DIR"
cat > "$CFG" <<'JSON'
{
  "schema_version": "0.11.4",
  "behavior": {
    "general": {
      "autoLaunchOnLogin": true,
      "autoCheckForUpdates": false
    },
    "scrolling": {
      "reverse": { "vertical": true, "horizontal": true },
      "isDisableScrollAcceleration": true,
      "smooth": "always",
      "smoothMode": "animated",
      "isScrollSpeedEnabled": true,
      "scrollSpeed": 80
    },
    "pointer": {
      "isDisablePointerAcceleration": true,
      "isPointerSpeedEnabled": true,
      "pointerSpeed": 0.5,
      "isSensitivityEnabled": false,
      "sensitivity": 800
    }
  }
}
JSON
ok "Config written to ~/.linearmouse/linearmouse.json"

# ---------- 3. System defaults ----------
defaults write -g com.apple.mouse.scaling -float 1.0 2>/dev/null
defaults write -g com.apple.swipescrolldirection -bool true 2>/dev/null
defaults write -g com.apple.scrollwheel.scaling -float 1.5 2>/dev/null
defaults write -g com.apple.trackpad.scaling -float 2.0 2>/dev/null
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true 2>/dev/null
defaults write com.apple.AppleMultitouchTrackpad Dragging -bool true 2>/dev/null
defaults write com.apple.AppleMultitouchTrackpad TrackpadScroll -bool true 2>/dev/null
defaults write com.apple.AppleMultitouchTrackpad TrackpadHorizScroll -bool true 2>/dev/null
ok "Mouse & trackpad defaults applied"

# ---------- 4. Auto-launch agent ----------
AGENT="$HOME/Library/LaunchAgents/com.linearmouse.autostart.plist"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$AGENT" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.linearmouse.autostart</string>
  <key>ProgramArguments</key>
  <array><string>/usr/bin/open</string><string>$LM</string></array>
  <key>RunAtLoad</key><true/>
</dict>
</plist>
PLIST
ok "Auto-launch agent created"

# ---------- 5. Launch it ----------
[ -d "$LM" ] && open "$LM" 2>/dev/null && ok "LinearMouse launched"

killall SystemUIServer 2>/dev/null

echo ""
echo "  ${BOLD}${YELLOW}IMPORTANT — one manual step:${RESET}"
echo "    System Settings > Privacy & Security > Accessibility"
echo "    → enable ${BOLD}LinearMouse${RESET}"
echo ""
echo "  ${DIM}Without Accessibility permission, acceleration stays on.${RESET}"
echo "  ${DIM}What this does: pointer moves 1:1 with your hand +${RESET}"
echo "  ${DIM}inertial smooth scrolling — exactly like the trackpad.${RESET}"
echo ""
