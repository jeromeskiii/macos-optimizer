#!/bin/bash
# Profile: external 2K / 1440p gaming monitor @ 165 Hz
# Sets 1920x1080 HiDPI (Retina-sharp) at the monitor's max refresh.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DP="$HERE/../bin/displayplacer"
[ -x "$DP" ] || { echo "Run: bash $HERE/apply.sh   (to install displayplacer first)"; exit 1; }

EXT=$( "$DP" list 2>/dev/null | awk '/Persistent screen id/{id=$5} /external screen/{print id; exit}' )
INT=$( "$DP" list 2>/dev/null | awk '/Persistent screen id/{id=$5} /built in screen/{print id; exit}' )

echo "  Applying: external 2K @ 1920x1080 HiDPI 165Hz"
CMD=()
[ -n "${EXT:-}" ] && CMD+=("id:${EXT} res:1920x1080 hz:165 color_depth:8 enabled:true scaling:on origin:(0,0) degree:0")
[ -n "${INT:-}" ] && CMD+=("id:${INT} res:1920x1200 hz:60 color_depth:8 enabled:true scaling:off origin:(-1920,-1200) degree:0")
"$DP" "${CMD[@]}" 2>/dev/null && echo "  ✓ Applied" || echo "  ! Failed — check Screen Recording permission"
