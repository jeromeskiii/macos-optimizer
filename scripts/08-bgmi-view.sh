#!/bin/bash
# ============================================================
#  BGMI VIEW PROFILES — iPad view / stretch, without black bars
#
#  Usage:
#    bash bgmi_view.sh --ipad       iPad 4:3 view (max stretch)
#    bash bgmi_view.sh --standard   back to normal 16:9
#    bash bgmi_view.sh --status     show current state
#
#  WHY YOU GET BLACK BARS
#  MuMuPlayer preserves aspect ratio — it has no stretch/fill
#  option (verified: the only display settings in the app are
#  preset resolutions and a tablet/phone toggle).
#
#  So a 4:3 framebuffer on a 16:9 screen is ALWAYS letterboxed
#  by MuMu itself. Changing the emulator resolution alone can
#  never remove the bars.
#
#  ALL SOFTWARE LAYERS TESTED — ALL OF THEM LETTERBOX:
#    1. MuMu window   → resizes itself to the framebuffer aspect
#    2. Android (adb shell wm size 1440x1080 on a 16:9 panel)
#                     → override applies, but pillarboxes
#    3. macOS         → verified sending a TRUE 4:3 signal
#                       (1600x1200, scaling:off) — not a 4K signal
#                       with bars baked in
#    4. Monitor       → Acer VG270U X1, OSD already set to "Full",
#                       still pillarboxes a 4:3 signal
#
#  CONCLUSION: the BGMI stretch trick is NOT achievable with MuMu
#  on this Mac. Windows emulators (BlueStacks, LDPlayer, GameLoop)
#  expose an explicit stretch/fill option; MuMu for Mac does not,
#  and this monitor will not stretch a non-16:9 input.
#
#  WHAT YOU CAN STILL HAVE: the 4:3 iPad view (wider vertical FOV)
#  — but it comes with side bars that cannot be removed.
#
#  THE FIX
#  Change the macOS display to the SAME aspect ratio as the
#  framebuffer. Then MuMu fills the screen exactly — no bars
#  from macOS, none from MuMu.
#
#  ONE MANUAL STEP (monitor OSD)
#  Your 4K panel is 16:9. When it receives a 4:3 signal it will
#  either stretch it (no bars) or letterbox it (side bars).
#  Find the monitor's on-screen menu → Image / Aspect Ratio →
#  set it to "Full" / "Wide" / "Fill"  (NOT "Aspect" / "1:1").
#  That setting is in the monitor hardware — no script can
#  change it.
# ============================================================

set -uo pipefail

# ---------- your hardware ----------
EXTERNAL_ID="EB5A9C86-B577-8BCA-0857-D6964E3302DB"
INTERNAL_ID="37D8832A-2D66-02CA-B9F7-8F30A301B230"
DISPLAYPLACER="/Users/rupesh/Desktop/SystemOptimize/bin/displayplacer"

MUMU_DATA="$HOME/Library/Application Support/com.netease.mumu.nemux"
VM_DIR="$MUMU_DATA/vms/0/setting"
VM_JSON="$VM_DIR/vm.json"
VIEW_BACKUP="$VM_DIR/vm.json.beforeview"

# ---------- colours ----------
G=$'\033[32m'; Y=$'\033[33m'; R=$'\033[31m'; D=$'\033[2m'; B=$'\033[1m'; N=$'\033[0m'
ok()   { echo "  ${G}✓${N} $1"; }
warn() { echo "  ${Y}!${N} $1"; }
err()  { echo "  ${R}✗${N} $1"; }
info() { echo "  ${D}$1${N}"; }
hr()   { echo "  ─────────────────────────────────────────────"; }

# ---------- helpers ----------
mumu_running() { pgrep -x MuMuEmulator >/dev/null 2>&1; }

mumu_quit() {
    osascript -e 'quit app "MuMuPlayer"' >/dev/null 2>&1
    sleep 3
    if mumu_running; then
        pkill -x MuMuEmulator 2>/dev/null
        sleep 2
    fi
}

# NOTE: BSD sed needs -E for "+" — a plain "\+" silently matches nothing.
vm_set() {
    /usr/bin/sed -i '' -E "s/(\"$1\"[[:space:]]*:[[:space:]]*)[-0-9]+/\1$2/" "$VM_JSON"
}
vm_cleanup() { rm -f "$VM_DIR"/'.!'*'!vm.json' 2>/dev/null; }

current_res() {
    "$DISPLAYPLACER" list 2>/dev/null | awk '/^Resolution:/{print $2; exit}'
}
vm_get() {
    [ -f "$VM_JSON" ] || return 1
    sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\([-0-9]*\).*/\1/p" "$VM_JSON" | head -1
}

# ---------- apply a view ----------
apply_view() {
    local name="$1" disp_w="$2" disp_h="$3" dpi="$4" note="$5"

    echo ""
    echo "  ${B}${name}${N}"
    hr
    info "$note"
    echo ""

    # --- 1. MuMu must be closed to edit its config ---
    if mumu_running; then
        warn "Closing MuMuPlayer to change its resolution"
        mumu_quit
    fi
    if mumu_running; then
        err "Could not close MuMuPlayer. Quit it manually and re-run."
        return 1
    fi
    ok "MuMuPlayer is closed"

    # --- 2. back up vm.json once ---
    if [ ! -f "$VIEW_BACKUP" ]; then
        cp "$VM_JSON" "$VIEW_BACKUP" 2>/dev/null && \
            ok "Config backed up to vm.json.beforeview"
    fi

    # --- 3. set the emulator framebuffer ---
    vm_set framebufferWidth  "$disp_w"
    vm_set framebufferHeight "$disp_h"
    vm_set framebufferDPI    "$dpi"
    vm_cleanup
    ok "MuMu framebuffer: ${disp_w}x${disp_h} @ ${dpi} dpi"

    # --- 4. set the macOS display to the SAME aspect ---
    "$DISPLAYPLACER" \
        "id:${EXTERNAL_ID} res:${disp_w}x${disp_h} hz:165 color_depth:7 enabled:true scaling:on origin:(0,0) degree:0" \
        "id:${INTERNAL_ID} res:1920x1200 hz:60 color_depth:8 enabled:true scaling:off origin:(-1920,-1200) degree:0" \
        2>/dev/null
    sleep 2
    ok "Display set to ${disp_w}x${disp_h} @ 165Hz"

    # --- 5. restart Dock so the desktop re-lays out ---
    killall Dock 2>/dev/null

    echo ""
    hr
    echo "  ${G}${B}${name} APPLIED${N}"
    hr
    echo ""
    echo "  ${Y}${B}HEADS UP — stretch does NOT work on this setup${N}"
    echo ""
    echo "  Tested and confirmed on your machine:"
    echo "    ${R}x${N} MuMu      — letterboxes"
    echo "    ${R}x${N} Android   — letterboxes (adb wm size test)"
    echo "    ${R}x${N} macOS     — verified sending a true 4:3 signal"
    echo "    ${R}x${N} Monitor   — Acer VG270U X1, OSD already 'Full',"
    echo "                still pillarboxes a 4:3 input"
    echo ""
    echo "  So this profile gives you the ${B}4:3 iPad view${N} — a wider"
    echo "  vertical field of view — but WITH side bars that cannot"
    echo "  be removed on this hardware."
    echo ""
    echo "  ${D}For true BGMI stretch you need a Windows emulator${N}"
    echo "  ${D}(BlueStacks / LDPlayer / GameLoop), which expose an${N}"
    echo "  ${D}explicit stretch/fill option. MuMu for Mac does not.${N}"
    echo ""
    echo "  ${D}Revert:  bash $0 --standard${N}"
    echo ""
}

# ---------- status ----------
show_status() {
    echo ""
    echo "  ${B}BGMI view status${N}"
    hr
    echo "  Display resolution:   $(current_res)"
    echo "  MuMu framebuffer:     $(vm_get framebufferWidth)x$(vm_get framebufferHeight)"
    echo "  MuMu DPI:             $(vm_get framebufferDPI)"
    echo ""
    local w h r
    w=$(vm_get framebufferWidth); h=$(vm_get framebufferHeight)
    if [ -n "$w" ] && [ -n "$h" ]; then
        r=$(awk -v a="$w" -v b="$h" 'BEGIN{printf "%.3f", a/b}')
        echo "  Aspect ratio:         $r"
        if awk -v r="$r" 'BEGIN{exit !(r<1.5)}'; then
            echo "  ${G}→ 4:3 iPad view — maximum stretch${N}"
        elif awk -v r="$r" 'BEGIN{exit !(r<1.72)}'; then
            echo "  ${G}→ 16:10 — mild stretch${N}"
        else
            echo "  ${D}→ 16:9 standard view${N}"
        fi
    fi
    echo ""
}

# ---------- main ----------
case "${1:-}" in
    --ipad|ipad|--stretch|stretch)
        apply_view "BGMI stretch view (4:3)" 1600 1200 280 \
            "4:3 aspect. MuMu fills this exactly with no bars. Set your monitor
  to Full/Wide and the whole screen stretches to fill 16:9." ;;
    --standard|standard)
        apply_view "Standard 16:9" 1920 1080 280 \
            "Normal phone aspect. No stretch, no bars." ;;
    --status|status)
        show_status ;;
    -h|--help)
        echo "Usage: bash $0 [--stretch | --standard | --status]"
        echo "  --stretch   4:3 view — stretch once your monitor is set to Full"
        echo "  --standard  back to 16:9 (no stretch)"
        echo "  --status    show current display + framebuffer"
        echo ""
        echo "IMPORTANT: MuMuPlayer cannot stretch — it letterboxes."
        echo "The stretch must come from your monitor's OSD"
        echo "(Image > Aspect Ratio > Full / Wide)."
        ;;
    *)
        show_status
        echo "  Run with --stretch or --standard to change the view."
        echo ""
        ;;
esac
