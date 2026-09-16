#!/bin/bash
# ============================================================
#  apply.sh — universal display configurator
#  Auto-detects your displays and applies the best HiDPI mode.
#
#  Usage:  bash display-profiles/apply.sh
#          bash display-profiles/apply.sh --list
#          bash display-profiles/apply.sh --hz 120
# ============================================================

set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$HERE/../bin"
DP="$BIN/displayplacer"

G=$'\033[32m'; Y=$'\033[33m'; D=$'\033[2m'; B=$'\033[1m'; C=$'\033[36m'; N=$'\033[0m'
ok() { echo "  ${G}✓${N} $1"; }
warn() { echo "  ${Y}!${N} $1"; }

# ---------- Ensure displayplacer ----------
if [ ! -x "$DP" ]; then
    mkdir -p "$BIN"
    URL="https://github.com/jakehilborn/displayplacer/releases/download/v1.4.0/displayplacer-apple-v140"
    [ "$(uname -m)" != "arm64" ] && URL="https://github.com/jakehilborn/displayplacer/releases/download/v1.4.0/displayplacer-intel-v140"
    echo "  ${D}Downloading displayplacer...${N}"
    curl -sL "$URL" -o "$DP" 2>/dev/null && chmod +x "$DP" || { warn "Download failed"; exit 1; }
fi

LIST=$("$DP" list 2>/dev/null)

if [ "${1:-}" = "--list" ] || [ "${1:-}" = "-l" ]; then
    echo "$LIST"
    exit 0
fi

echo ""
echo "${B}${C}  Display Profile Applier${N}"
echo ""

# ---------- Parse displays ----------
EXT_ID=$(echo "$LIST" | awk '/Persistent screen id/{id=$5} /external screen/{print id; exit}')
INT_ID=$(echo "$LIST" | awk '/Persistent screen id/{id=$5} /built in screen/{print id; exit}')

echo "  ${D}Detected:${N}"
[ -n "${EXT_ID:-}" ] && echo "    External: $EXT_ID" || echo "    External: none"
[ -n "${INT_ID:-}" ] && echo "    Internal: $INT_ID" || echo "    Internal: none"
echo ""

# ---------- Preferred refresh rate ----------
PREF_HZ="${2:-}"
if [ "${1:-}" = "--hz" ]; then PREF_HZ="$2"; fi

# ---------- Build the config command ----------
CMD=()

if [ -n "${EXT_ID:-}" ]; then
    # Find best HiDPI 1920x1080 mode for external
    if [ -n "$PREF_HZ" ]; then
        MODE=$(echo "$LIST" | grep -A200 "$EXT_ID" | grep -m1 "res:1920x1080 hz:${PREF_HZ} .*scaling:on")
    fi
    if [ -z "${MODE:-}" ]; then
        MODE=$(echo "$LIST" | grep -A200 "$EXT_ID" | grep -m1 "res:1920x1080 .*scaling:on")
    fi
    HZ=$(echo "$MODE" | grep -oE "hz:[0-9]+" | cut -d: -f2)
    [ -z "${HZ:-}" ] && HZ=60
    ok "External: 1920x1080 HiDPI @ ${HZ}Hz"
    CMD+=("id:${EXT_ID} res:1920x1080 hz:${HZ} color_depth:8 enabled:true scaling:on origin:(0,0) degree:0")
fi

if [ -n "${INT_ID:-}" ]; then
    ok "Internal: native @ 60Hz"
    CMD+=("id:${INT_ID} res:1920x1200 hz:60 color_depth:8 enabled:true scaling:off origin:(-1920,-1200) degree:0")
fi

if [ ${#CMD[@]} -eq 0 ]; then
    warn "No displays detected."
    exit 1
fi

echo ""
echo "  ${D}Applying...${N}"
if "$DP" "${CMD[@]}" 2>/dev/null; then
    ok "Display configuration applied"
else
    warn "Failed — grant Screen Recording permission to Terminal, then retry"
    echo "      System Settings > Privacy & Security > Screen Recording"
fi

echo ""
echo "  ${D}Verify with:  ./bin/displayplacer list | head -10${N}"
echo ""
