#!/bin/bash
# Profile: generic external display — auto-detects the best HiDPI mode
# Works with any monitor. Picks 1920x1080 HiDPI at the highest refresh.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DP="$HERE/../bin/displayplacer"
[ -x "$DP" ] || { echo "Run: bash $HERE/apply.sh   (to install displayplacer first)"; exit 1; }

LIST=$("$DP" list 2>/dev/null)
EXT=$(echo "$LIST" | awk '/Persistent screen id/{id=$5} /external screen/{print id; exit}')
INT=$(echo "$LIST" | awk '/Persistent screen id/{id=$5} /built in screen/{print id; exit}')

if [ -z "${EXT:-}" ]; then
    echo "  ! No external display found. Attach a monitor and retry."
    exit 1
fi

MODE=$(echo "$LIST" | grep -A300 "$EXT" | grep -m1 "res:1920x1080 .*scaling:on")
HZ=$(echo "$MODE" | grep -oE "hz:[0-9]+" | cut -d: -f2)
[ -z "${HZ:-}" ] && HZ=60

echo "  Applying: external @ 1920x1080 HiDPI ${HZ}Hz"
CMD=("id:${EXT} res:1920x1080 hz:${HZ} color_depth:8 enabled:true scaling:on origin:(0,0) degree:0")
[ -n "${INT:-}" ] && CMD+=("id:${INT} res:1920x1200 hz:60 color_depth:8 enabled:true scaling:off origin:(-1920,-1200) degree:0")
"$DP" "${CMD[@]}" 2>/dev/null && echo "  ✓ Applied" || echo "  ! Failed — check Screen Recording permission"
