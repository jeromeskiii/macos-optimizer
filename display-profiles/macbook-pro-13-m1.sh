#!/bin/bash
# Profile: MacBook Pro 13" M1 — 1440x900 HiDPI 60Hz
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DP="$HERE/../bin/displayplacer"
[ -x "$DP" ] || { echo "Run: bash $HERE/apply.sh   (to install displayplacer first)"; exit 1; }

INT=$( "$DP" list 2>/dev/null | awk '/Persistent screen id/{id=$5} /built in screen/{print id; exit}' )
[ -z "${INT:-}" ] && { echo "  ! No internal display detected"; exit 1; }

echo '  Applying: MacBook Pro 13" M1 — 1440x900 HiDPI 60Hz'
"$DP" "id:${INT} res:1440x900 hz:60 color_depth:8 enabled:true scaling:on origin:(0,0) degree:0" 2>/dev/null \
    && echo "  ✓ Applied" \
    || echo "  ! Failed — check Screen Recording permission"
