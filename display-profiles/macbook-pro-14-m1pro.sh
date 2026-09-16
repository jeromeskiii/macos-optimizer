#!/bin/bash
# Profile: MacBook Pro 14" (M1 Pro / M2 Pro / M3 Pro) — internal 120 Hz ProMotion
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DP="$HERE/../bin/displayplacer"
[ -x "$DP" ] || { echo "Run: bash $HERE/apply.sh   (to install displayplacer first)"; exit 1; }

INT=$( "$DP" list 2>/dev/null | awk '/Persistent screen id/{id=$5} /built in screen/{print id; exit}' )
[ -z "${INT:-}" ] && { echo "  ! No internal display detected"; exit 1; }

echo "  Applying: MacBook Pro 14\" @ 1512x982 HiDPI 120Hz"
"$DP" "id:${INT} res:1512x982 hz:120 color_depth:10 enabled:true scaling:on origin:(0,0) degree:0" 2>/dev/null \
    && echo "  ✓ Applied (10-bit color for ProMotion)" \
    || echo "  ! Failed — check Screen Recording permission"
