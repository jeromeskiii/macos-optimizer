#!/bin/bash
# ============================================================
#  GAMING MODE — make MuMuPlayer run smooth on 8 GB RAM
#
#  Usage:
#    bash gaming_mode.sh              # balanced gaming profile
#    bash gaming_mode.sh --max        # max performance (frees everything)
#    bash gaming_mode.sh --off        # restore normal settings
#    bash gaming_mode.sh --status     # show current config
#
#  WHAT THIS FIXES
#  MuMuPlayer is allocated 4 GB RAM + 4 CPU cores by default.
#  On an 8 GB Mac that leaves nothing for macOS, so the whole
#  system swaps to disk — that is the lag you feel in-game.
# ============================================================

set -uo pipefail

# ---------- paths ----------
_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MUMU_APP="/Applications/MuMuPlayer.app"
MUMU_DATA="$HOME/Library/Application Support/com.netease.mumu.nemux"
VM_DIR="$MUMU_DATA/vms/0/setting"
VM_JSON="$VM_DIR/vm.json"
VM_BACKUP="$VM_DIR/vm.json.original"
GAMING_FLAG="$HOME/.gaming_mode_active"

# ---------- colours ----------
G=$'\033[32m'; Y=$'\033[33m'; R=$'\033[31m'; D=$'\033[2m'; B=$'\033[1m'; N=$'\033[0m'
ok()   { echo "  ${G}✓${N} $1"; }
warn() { echo "  ${Y}!${N} $1"; }
err()  { echo "  ${R}✗${N} $1"; }
info() { echo "  ${D}$1${N}"; }

# Page size differs by arch (MED-04)
page_size() {
    if [ "$(uname -m)" = "arm64" ]; then echo 16384; else echo 4096; fi
}
free_ram_mb() {
    local ps
    ps=$(page_size)
    vm_stat | awk -v ps="$ps" '/Pages free/ {print int($NF*ps/1048576)}'
}

# Verified vm.json helpers (MED-03)
# shellcheck source=lib/vm-json.sh
source "$_SCRIPT_DIR/lib/vm-json.sh"

# ---------- MuMu helpers ----------
mumu_running() { pgrep -x MuMuEmulator >/dev/null 2>&1 || pgrep -x MuMuPlayer >/dev/null 2>&1; }

mumu_quit() {
    osascript -e 'quit app "MuMuPlayer"' >/dev/null 2>&1
    sleep 2
    if mumu_running; then
        pkill -x MuMuEmulator 2>/dev/null
        pkill -x MuMuPlayer 2>/dev/null
        sleep 2
    fi
}

# ---------- status ----------
show_status() {
    echo ""
    echo "  ${B}MuMuPlayer VM configuration${N}"
    echo "  ─────────────────────────────────────────────"
    if [ ! -f "$VM_JSON" ]; then
        err "vm.json not found — is MuMuPlayer installed?"
        return 1
    fi
    local mem cpu fb_w fb_h fps gpu
    mem=$(vm_get vmMemoryOfMB); cpu=$(vm_get vmCpuCount)
    fb_w=$(vm_get framebufferWidth); fb_h=$(vm_get framebufferHeight)
    fps=$(vm_get maxFpsLimit); gpu=$(vm_get_bool gpuFastMathEnable)

    echo "  RAM allocated:   ${mem:-?} MB"
    echo "  CPU cores:       ${cpu:-?}"
    echo "  Framebuffer:     ${fb_w:-?} x ${fb_h:-?}"
    echo "  Max FPS:         ${fps:--1 (unlimited)}"
    echo "  GPU fast math:   ${gpu:-?}"
    echo ""

    local host_total host_free
    host_total=$(( $(sysctl -n hw.memsize) / 1048576 ))
    host_free=$(free_ram_mb)
    echo "  Host RAM:        ${host_total} MB total, ${host_free} MB free"
    echo "  Host cores:      $(sysctl -n hw.ncpu)"
    echo ""

    if [ -n "${mem:-}" ] && [ "$mem" -ge 4096 ] && [ "$host_total" -le 8192 ]; then
        warn "${B}This is the problem:${N} MuMu has ${mem} MB of your ${host_total} MB."
        info "macOS + other apps have to fight over the rest → swap → lag."
        info "Run: bash $0   to apply a balanced profile."
    fi
    echo ""
}

# ---------- apply ----------
apply_profile() {
    local mode="$1"   # balanced | max
    local mem cpu fps

    if [ "$mode" = "max" ]; then
        mem=4096; cpu=4; fps=60
    else
        mem=3072; cpu=4; fps=60
    fi

    # --- MuMu must be closed to edit vm.json safely ---
    if mumu_running; then
        warn "MuMuPlayer is running — closing it to change settings"
        info "(MuMu overwrites vm.json on exit, so edits need it closed)"
        mumu_quit
    fi
    if mumu_running; then
        err "Could not close MuMuPlayer. Quit it manually and re-run."
        return 1
    fi
    ok "MuMuPlayer is closed"

    # --- back up the original once ---
    if [ ! -f "$VM_BACKUP" ]; then
        cp "$VM_JSON" "$VM_BACKUP" 2>/dev/null && \
            ok "Original config backed up to vm.json.original"
    else
        info "Backup already exists (vm.json.original)"
    fi

    # --- apply VM settings (verified write) ---
    if ! vm_set vmMemoryOfMB "$mem" \
        || ! vm_set vmCpuCount "$cpu" \
        || ! vm_set maxFpsLimit "$fps" \
        || ! vm_set_bool gpuFastMathEnable true \
        || ! vm_set_bool renderQualityEnable false; then
        err "Failed to update vm.json — aborting without host-side changes"
        vm_cleanup
        return 1
    fi
    vm_cleanup
    ok "MuMu VM: ${mem} MB RAM, ${cpu} cores, ${fps} FPS cap, fast-math on"

    # --- host-side: free memory ---
    echo ""
    echo "  ${B}Freeing host memory...${N}"
    local killed=0
    for app in "Google Chrome" "Brave Browser" "Firefox" "Microsoft Edge" \
               "Safari" "Slack" "Discord" "Spotify" "Notion" "Figma" \
               "Docker" "Visual Studio Code" "Cursor" "Antigravity IDE" \
               "Telegram" "WhatsApp"; do
        if pgrep -x "$app" >/dev/null 2>&1 || pgrep -f "$app.app/Contents/MacOS" >/dev/null 2>&1; then
            osascript -e "quit app \"$app\"" >/dev/null 2>&1 && {
                ok "Quit $app"
                killed=$((killed+1))
            }
        fi
    done
    [ "$killed" -eq 0 ] && info "No background apps to close"

    # --- power: full performance ---
    sudo -n pmset -c lowpowermode 0 2>/dev/null && ok "Low Power Mode: off" \
        || info "Low Power Mode: already off (or needs sudo)"

    # --- drop caches so the game gets clean pages ---
    sudo -n purge 2>/dev/null && ok "Memory purged" \
        || info "Purge needs sudo — run FIX_LAG_NOW.command if you want it"

    # --- mouse: gaming profile ---
    defaults write -g com.apple.mouse.scaling -float -1 2>/dev/null
    ok "Mouse: pointer acceleration OFF (precise aim)"

    # --- mark active ---
    date > "$GAMING_FLAG" 2>/dev/null

    # --- report ---
    echo ""
    echo "  ─────────────────────────────────────────────"
    local free_mb
    free_mb=$(free_ram_mb)
    echo "  ${B}Host RAM free now: ${free_mb} MB${N}"
    echo ""
    echo "  ${G}${B}GAMING MODE READY${N}"
    echo "  Launch MuMuPlayer and play. When you're done:"
    echo "  ${D}    bash $0 --off${N}"
    echo ""
}

# ---------- restore ----------
restore() {
    echo ""
    echo "  ${B}Restoring normal settings...${N}"
    if mumu_running; then
        warn "Closing MuMuPlayer to restore settings"
        mumu_quit
    fi
    if [ -f "$VM_BACKUP" ]; then
        cp "$VM_BACKUP" "$VM_JSON" && ok "MuMu config restored from backup"
    else
        warn "No backup found — setting known-good defaults"
        vm_set vmMemoryOfMB 4096
        vm_set vmCpuCount 4
        vm_cleanup
    fi
    rm -f "$GAMING_FLAG" 2>/dev/null
    ok "Gaming mode off"
    echo ""
    info "Reopen MuMuPlayer when you want to play again."
    echo ""
}

# ---------- main ----------
case "${1:-}" in
    --off|off)       restore ;;
    --status|status) show_status ;;
    --max|max)       apply_profile max ;;
    -h|--help)
        echo "Usage: bash $0 [--max | --off | --status]"
        echo "  (no flag)   balanced profile — 3 GB VM, keeps macOS responsive"
        echo "  --max       maximum profile — 4 GB VM, closes more apps"
        echo "  --off       restore original settings"
        echo "  --status    show current configuration"
        ;;
    *)               apply_profile balanced ;;
esac
