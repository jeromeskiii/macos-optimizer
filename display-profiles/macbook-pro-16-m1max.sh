#!/bin/bash
# Profile: MacBook Pro 16" M1 Max — 1728x1117 HiDPI 120Hz
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DP="$HERE/../bin/displayplacer"
[ -x "$DP" ] || { echo "Run: bash $HERE/apply.sh   (to install displayplacer first)"; exit 1; }

INT=$( "$DP" list 2>/dev/null | awk '/Persistent screen id/{id=$5} /built in screen/{print id; exit}' )
[ -z "${INT:-}" ] && { echo "  ! No internal display detected"; exit 1; }

echo '  Applying: MacBook Pro 16" M1 Max — 1728x1117 HiDPI 120Hz'
"$DP" "id:${INT} res:1728x1117 hz:120 color_depth:10 enabled:true scaling:on origin:(0,0) degree:0" 2>/dev/null \
    && echo "  ✓ Applied" \
    || echo "  ! Failed — check Screen Recording permission"
