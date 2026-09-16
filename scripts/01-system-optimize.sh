#!/bin/bash
# ============================================================
#  01 — System Performance Optimization
#  Reduces UI lag and makes the Mac feel snappier.
#  No sudo required. Fully reversible (see undo-restore.sh).
# ============================================================

set -uo pipefail

GREEN=$'\033[32m'; DIM=$'\033[2m'; RESET=$'\033[0m'
ok() { echo "  ${GREEN}✓${RESET} $1"; }

echo "  Optimizing UI performance..."
echo ""

# --- Reduce motion & transparency (biggest perceived-speed win) ---
defaults write com.apple.universalaccess reduceMotion -bool true 2>/dev/null
defaults write com.apple.universalaccess reduceTransparency -bool true 2>/dev/null
ok "Reduce motion & transparency: ON"

# --- Window animations ---
defaults write NSGlobalDomain NSAutomaticWindowAnimationsEnabled -bool false 2>/dev/null
defaults write NSGlobalDomain NSWindowResizeTime -float 0.001 2>/dev/null
defaults write NSGlobalDomain NSAutomaticWindowAnimationsEnabled -bool false 2>/dev/null
ok "Window animations: minimized"

# --- Keyboard repeat (snappier typing) ---
defaults write NSGlobalDomain InitialKeyRepeat -int 15 2>/dev/null
defaults write NSGlobalDomain KeyRepeat -int 2 2>/dev/null
ok "Keyboard repeat: fast (15 / 2)"

# --- Dock ---
defaults write com.apple.dock autohide-delay -float 0 2>/dev/null
defaults write com.apple.dock autohide-time-modifier -float 0.15 2>/dev/null
defaults write com.apple.dock launchanim -bool false 2>/dev/null
defaults write com.apple.dock mineffect -string "scale" 2>/dev/null
defaults write com.apple.dock minimize-to-application -bool true 2>/dev/null
ok "Dock: instant, scale minimize, no launch animation"

# --- Finder ---
defaults write com.apple.finder DisableAllAnimations -bool true 2>/dev/null
defaults write com.apple.finder FinderSpawnTabScrollAnimation -bool false 2>/dev/null
defaults write com.apple.finder AnimateInfoPanes -bool false 2>/dev/null
defaults write com.apple.finder AnimateSnapToGrid -bool false 2>/dev/null
defaults write com.apple.finder _FXSortFoldersFirst -bool true 2>/dev/null
defaults write com.apple.finder FXPreferredViewStyle -string "clmv" 2>/dev/null
ok "Finder: animations off, folders first, list view"

# --- Misc speed wins ---
defaults write com.apple.dashboard mcx-disabled -bool true 2>/dev/null
ok "Dashboard: disabled"

defaults write com.apple.frameworks.diskimages skip-verify -bool true 2>/dev/null
defaults write com.apple.frameworks.diskimages skip-verify-remote -bool true 2>/dev/null
ok "Disk image verification: off (faster installs)"

defaults write com.apple.menuextra.battery ShowPercent -string "YES" 2>/dev/null
ok "Battery percentage: shown"

defaults write com.apple.screencapture disable-shadow -bool true 2>/dev/null
ok "Screenshot shadows: off"

defaults write NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false 2>/dev/null
defaults write NSGlobalDomain NSDocumentSaveNewDocumentsToCloud -bool false 2>/dev/null
ok "Auto-period off, default save to local disk"

# --- Restart affected services ---
echo ""
echo "  ${DIM}Restarting Dock, Finder, SystemUIServer...${RESET}"
killall Dock 2>/dev/null
killall Finder 2>/dev/null
killall SystemUIServer 2>/dev/null
ok "Services restarted"

echo ""
ok "Performance optimization complete."
echo "  ${DIM}Some settings need a logout or reboot for full effect.${RESET}"
echo ""
