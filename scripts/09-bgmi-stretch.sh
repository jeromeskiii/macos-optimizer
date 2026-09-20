#!/bin/bash
# ============================================================
#  BGMI STRETCH
#
#  MuMu stays at its NORMAL resolution. Nothing about the
#  emulator's framebuffer is changed.
#
#  The stretch comes from a rendering bug in BGMI / Android 12
#  that fires during a split-view to fullscreen transition: the
#  surface never recomputes its aspect, so the image fills the
#  window stretched instead of letterboxing.
#
#  Setting a 4:3 framebuffer is NOT the answer — that produces
#  the iPad view WITH black bars, which is the opposite of what
#  we want.
#
#  Usage:
#    bash bgmi_stretch.sh                  launch and trigger
#    bash bgmi_stretch.sh --stretch-only   re-trigger on running MuMu
#    bash bgmi_stretch.sh --off            reset to normal
#    bash bgmi_stretch.sh --check          test Accessibility permission
# ============================================================

set -uo pipefail

VM_JSON="$HOME/Library/Application Support/com.netease.mumu.nemux/vms/0/setting/vm.json"
VM_DIR="$(dirname "$VM_JSON")"
DP="/Users/rupesh/Desktop/SystemOptimize/bin/displayplacer"
EXT_ID="EB5A9C86-B577-8BCA-0857-D6964E3302DB"
INT_ID="37D8832A-2D66-02CA-B9F7-8F30A301B230"

G=$'\033[32m'; Y=$'\033[33m'; R=$'\033[31m'; D=$'\033[2m'; B=$'\033[1m'; N=$'\033[0m'
ok()   { echo "  ${G}ok${N} $1"; }
warn() { echo "  ${Y}!!${N} $1"; }
err()  { echo "  ${R}xx${N} $1"; }
info() { echo "  ${D}$1${N}"; }
hr()   { echo "  ---------------------------------------------"; }

mumu_running() { pgrep -x MuMuEmulator >/dev/null 2>&1; }

clean_temp_files() {
    find "$VM_DIR" -maxdepth 1 -name '.*!vm.json' -delete 2>/dev/null
    true
}

set_framebuffer() {
    local w="$1" h="$2"
    /usr/bin/sed -i '' -E "s/(\"framebufferWidth\"[[:space:]]*:[[:space:]]*)[-0-9]+/\1${w}/" "$VM_JSON"
    /usr/bin/sed -i '' -E "s/(\"framebufferHeight\"[[:space:]]*:[[:space:]]*)[-0-9]+/\1${h}/" "$VM_JSON"
    clean_temp_files
}

get_framebuffer() {
    local w h
    w=$(sed -n 's/.*"framebufferWidth"[[:space:]]*:[[:space:]]*\([0-9]*\).*/\1/p' "$VM_JSON" | head -1)
    h=$(sed -n 's/.*"framebufferHeight"[[:space:]]*:[[:space:]]*\([0-9]*\).*/\1/p' "$VM_JSON" | head -1)
    echo "${w}x${h}"
}

set_display_normal() {
    "$DP" \
      "id:${EXT_ID} res:1920x1080 hz:165 color_depth:7 enabled:true scaling:on origin:(0,0) degree:0" \
      "id:${INT_ID} res:1920x1200 hz:60 color_depth:8 enabled:true scaling:off origin:(-1920,-1200) degree:0" \
      2>/dev/null
    true
}

have_accessibility() {
    osascript -e 'tell application "System Events" to return name of first process' >/dev/null 2>&1
}

require_accessibility() {
    if have_accessibility; then
        return 0
    fi
    echo ""
    echo "  ${R}${B}NEEDS ACCESSIBILITY PERMISSION${N}"
    hr
    echo ""
    echo "  Triggering the fullscreen transition needs control of"
    echo "  the MuMu window, which macOS blocks without permission."
    echo ""
    echo "  ${B}Nothing has been changed.${N} MuMu keeps its normal"
    echo "  resolution either way."
    echo ""
    echo "  ${Y}${B}ONE-TIME SETUP:${N}"
    echo "    1. System Settings - Privacy & Security - Accessibility"
    echo "    2. Click +  then  Applications - Utilities - Terminal"
    echo "    3. Switch it ON"
    echo "    4. Run this script again"
    echo ""
    info "You can switch the permission back off after playing."
    echo ""
    return 1
}

trigger_stretch() {
    local out
    out=$(osascript <<'EOS' 2>&1
tell application "System Events"
    set tp to missing value
    repeat with p in (every process whose background only is false)
        try
            if (name of p) contains "MuMu" then
                set tp to p
                exit repeat
            end if
        end try
    end repeat
    if tp is missing value then return "NO_PROC"

    tell tp
        if (count of windows) is 0 then return "NO_WINDOW"
        set w to window 1

        -- leave fullscreen if already there
        try
            if (value of attribute "AXFullScreen" of w) is true then
                set value of attribute "AXFullScreen" of w to false
                delay 1
            end if
        end try

        -- STEP 1: split-view half. Snap to the left half of the screen.
        -- Finder must be the other half for a true Split View, so we
        -- also nudge Finder into the right half.
        try
            tell application "Finder" to activate
            delay 0.4
            if (count of windows of process "Finder") > 0 then
                set fw to window 1 of process "Finder"
                set position of fw to {960, 0}
                set size of fw to {960, 1080}
            end if
        end try
        try
            tell application "MuMuPlayer" to activate
        end try
        delay 0.3
        try
            set position of w to {0, 0}
            set size of w to {960, 1080}
        end try

        -- STEP 2: FAST fullscreen pull. The user reports the bug
        -- fires on a quick transition, so keep the delay minimal.
        set value of attribute "AXFullScreen" of w to true
        return "OK"
    end tell
end tell
EOS
)
    case "$out" in
        *OK*)        ok "Split-view then fast fullscreen fired - should be stretched"; return 0 ;;
        *NO_PROC*)   err "MuMuPlayer is not running"; return 1 ;;
        *NO_WINDOW*) err "No MuMu window - is the emulator booted?"; return 1 ;;
        *not\ allowed*|*privilege*|*assistive*|*-10004*|*-1728*|*not\ authorized*)
                     err "macOS blocked window control - grant Accessibility"; return 2 ;;
        *)           err "Unexpected result: $out"; return 1 ;;
    esac
}

launch_and_trigger() {
    echo ""
    echo "  ${B}BGMI stretch${N} - MuMu stays at NORMAL resolution"
    hr

    require_accessibility || return 1
    ok "Accessibility permission confirmed"

    if mumu_running; then
        warn "Closing MuMuPlayer to check its resolution"
        osascript -e 'quit app "MuMuPlayer"' >/dev/null 2>&1
        sleep 3
        if mumu_running; then
            pkill -x MuMuEmulator 2>/dev/null
            sleep 2
        fi
    fi

    local fb
    fb=$(get_framebuffer)
    if [ "$fb" = "1920x1080" ]; then
        ok "MuMu resolution: ${fb} (normal - correct)"
    else
        set_framebuffer 1920 1080
        ok "MuMu resolution reset to 1920x1080 (was ${fb})"
    fi

    set_display_normal
    sleep 2
    ok "Display: 1920x1080 (16:9)"

    echo ""
    info "Launching MuMuPlayer - Android boot takes 60-90s..."
    open -a /Applications/MuMuPlayer.app 2>/dev/null

    local waited=0
    while [ "$waited" -lt 150 ]; do
        sleep 10
        waited=$((waited+10))
        if mumu_running; then break; fi
    done

    if ! mumu_running; then
        err "MuMu did not start"
        return 1
    fi
    ok "MuMuPlayer is up"
    sleep 10

    echo ""
    echo "  ${B}Triggering stretch (split-view then fullscreen)...${N}"
    trigger_stretch

    echo ""
    hr
    echo "  ${G}${B}DONE${N}"
    hr
    echo ""
    echo "  MuMu is at normal 1920x1080 and the transition has fired."
    echo ""
    echo "  ${Y}If it still letterboxes:${N} do your Split View trick by"
    echo "  hand once - that is the exact gesture the bug needs, and"
    echo "  the automated version only approximates it."
    echo ""
    info "Reset:  bash $0 --off"
    echo ""
}

reset_all() {
    echo ""
    echo "  Resetting to normal..."
    if mumu_running; then
        osascript -e 'quit app "MuMuPlayer"' >/dev/null 2>&1
        sleep 3
        if mumu_running; then
            pkill -x MuMuEmulator 2>/dev/null
            sleep 2
        fi
    fi
    set_framebuffer 1920 1080
    ok "MuMu resolution: 1920x1080"
    set_display_normal
    ok "Display: 1920x1080"
    echo ""
}

case "${1:-}" in
    --stretch-only|stretch)
        echo ""
        echo "  Re-triggering stretch"
        hr
        require_accessibility || exit 1
        if ! mumu_running; then
            err "MuMu is not running - launch it first"
            exit 1
        fi
        trigger_stretch
        echo ""
        ;;
    --off|off|--reset|reset)
        reset_all
        ;;
    --check)
        echo ""
        if have_accessibility; then
            ok "Accessibility permission: GRANTED"
        else
            err "Accessibility permission: MISSING"
            info "System Settings - Privacy & Security - Accessibility - enable Terminal"
        fi
        echo ""
        ;;
    -h|--help)
        echo "Usage: bash $0 [--stretch-only | --off | --check]"
        echo "  (no flag)       launch MuMu and trigger the stretch"
        echo "  --stretch-only  re-trigger on a running MuMu"
        echo "  --off           reset resolution and display to normal"
        echo "  --check         test Accessibility permission"
        echo ""
        echo "MuMu stays at NORMAL resolution. The stretch is a"
        echo "BGMI/Android 12 bug fired by the fullscreen transition."
        ;;
    *)
        launch_and_trigger
        ;;
esac
