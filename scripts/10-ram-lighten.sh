#!/usr/bin/env bash
# lighten.sh — permanent RAM/CPU relief for macOS
#
# Usage:
#   lighten.sh status                  Memory, swap, top hogs
#   lighten.sh kill-emulators          Force-quit MuMu and iOS Simulator now
#   lighten.sh purge                   sudo purge — clear inactive + reclaim swap
#   lighten.sh cleanup                 Unmount stale disk images, gentle cleanup
#   lighten.sh watch [minutes]         Install auto-kill of idle emulators (default 30)
#   lighten.sh unwatch                 Remove the auto-kill watcher
#   lighten.sh all                     kill-emulators + cleanup + purge
#   lighten.sh help                    Show this help
#
# Built for 8 GB Macs where MuMu / iOS Simulator / Safari tabs eat everything.

set -u
PATH=/usr/bin:/bin:/usr/sbin:/sbin:/usr/local/bin

LABEL="com.workbuddy.ram-guardian"
PLIST="$HOME/Library/LaunchAgents/${LABEL}.plist"
WATCH_SCRIPT="$HOME/Desktop/SystemOptimize/ram_guardian_watch.sh"
LOG_DIR="$HOME/.workbuddy-ai/ram-guardian"
WATCH_INTERVAL_SEC=300
DEFAULT_IDLE_MIN=30

c()  { printf "\033[1;36m%s\033[0m\n" "$*"; }
g()  { printf "\033[1;32m%s\033[0m\n" "$*"; }
y()  { printf "\033[1;33m%s\033[0m\n" "$*"; }
r()  { printf "\033[1;31m%s\033[0m\n" "$*"; }
b()  { printf "\033[1m%s\033[0m\n" "$*"; }
ok() { g "  ✓ $*"; }
warn(){ y "  ! $*"; }
err(){ r "  ✗ $*"; }
hr() { c ""; c "── $* ──"; c ""; }

confirm() {
    local prompt="${1:-Continue?}"
    local ans
    read -r -p "  $prompt [y/N] " ans
    [[ "$ans" =~ ^[Yy]$ ]]
}

# ── helpers ────────────────────────────────────────────────────────────────
mem_total_gb() { awk -v b="$(sysctl -n hw.memsize 2>/dev/null)" 'BEGIN{if(b>0) printf "%.1f", b/1073741824; else print "?"}'; }

swap_used_mb() {
    sysctl vm.swapusage 2>/dev/null | awk -F'[= ]+' '/used =/{print $3}' | awk '{printf "%.0f", $1}'
}

emu_targets() {
    {
        pgrep -x MuMuEmulator 2>/dev/null
        pgrep -x MuMuPlayer   2>/dev/null
        pgrep -x MuMuEmulatorGlue 2>/dev/null
        pgrep -x Simulator    2>/dev/null
        pgrep -x SimulatorTrampoline 2>/dev/null
        pgrep -f "launchd_sim" 2>/dev/null
    } | sort -un
}

emu_running() {
    [[ -n "$(emu_targets)" ]]
}

# ── status ──────────────────────────────────────────────────────────────────
cmd_status() {
    hr "MEMORY @ $(date '+%H:%M:%S')"
    local total_gb swap_mb
    total_gb=$(mem_total_gb)
    swap_mb=$(swap_used_mb)
    b "  Physical RAM : ${total_gb} GB"
    b "  Swap used    : ${swap_mb} MB"
    if [[ "${swap_mb:-0}" -ge 2000 ]]; then
        err "  Swap is heavy — only REBOOT fully clears it."
        b "  sudo purge helps but won't zero swap."
    fi

    # memory_pressure gives the clean System/Wired/Compressed breakdown
    local mp_pct
    mp_pct=$(memory_pressure -p percent 2>/dev/null | tr -d '[:space:]')
    if [[ "$mp_pct" =~ ^[0-9]+$ ]]; then
        if   (( mp_pct >= 70 )); then err "Pressure: ${mp_pct}%  (HIGH — system is swapping)"
        elif (( mp_pct >= 40 )); then warn "Pressure: ${mp_pct}%  (moderate)"
        else                          ok   "Pressure: ${mp_pct}%  (healthy)"
        fi
    fi

    hr "TOP 12 by RESIDENT MEMORY"
    # Use ps built-in -m sort to avoid piping through `sort` (which returns empty here).
    local top_mem
    top_mem=$(ps -Awwm -o pid,user,pcpu,pmem,rss,args 2>/dev/null | head -13)
    if [[ -z "$top_mem" ]]; then
        warn "  (could not read process list — try Activity Monitor)"
    else
        echo "$top_mem" | awk 'NR==1{print "  PID     USER    CPU%  MEM%  RSS      COMMAND"; next}
                               {rss=$5/1024; cmd=""; for(i=6;i<=NF;i++) cmd=cmd" "$i;
                                printf "  %-7s %-6s %4s  %4s  %6.0fMB  %s\n",$1,$2,$3,$4,rss,substr(cmd,1,90)}'
    fi

    hr "TOP 10 by CPU"
    local top_cpu
    top_cpu=$(ps -Awwr -o pid,user,pcpu,args 2>/dev/null | head -11)
    if [[ -z "$top_cpu" ]]; then
        warn "  (could not read process list)"
    else
        echo "$top_cpu" | awk 'NR==1{print "  PID     USER    CPU%  COMMAND"; next}
                               {cmd=""; for(i=4;i<=NF;i++) cmd=cmd" "$i;
                                printf "  %-7s %-6s %5s  %s\n",$1,$2,$3,substr(cmd,1,100)}'
    fi

    hr "EMULATORS / SIMULATORS"
    local mumu_p sim_p
    mumu_p=$(pgrep -x MuMuEmulator 2>/dev/null; pgrep -x MuMuPlayer 2>/dev/null) | head -1
    sim_p=$(pgrep -x Simulator 2>/dev/null) | head -1
    if [[ -n "$mumu_p" ]]; then ok "MuMu running        (PID $mumu_p)"; else b  "MuMu                : not running"; fi
    if [[ -n "$sim_p"  ]]; then ok "iOS Simulator run. (PID $sim_p)";  else b  "iOS Simulator       : not running"; fi

    hr "USER-MOUNTED DISK IMAGES"
    local user_dmgs
    user_dmgs=$(hdiutil info 2>/dev/null | awk '/image-path/{p=$3} /image-type/{if(p !~ /\/System\/Library\/AssetsV2/) print p; p=""}')
    # Count non-empty lines robustly (avoid grep -c newline quirks).
    local n
    n=$(printf '%s' "$user_dmgs" | awk 'NF{n++} END{print n+0}')
    if [[ "${n:-0}" -gt 0 ]]; then
        echo "  $n user DMG(s) mounted:"
        printf '%s\n' "$user_dmgs" | sed 's/^/    /'
    else
        ok "No user DMGs mounted."
    fi

    hr "RAM GUARDIAN"
    if launchctl list 2>/dev/null | grep -q "$LABEL"; then
        ok "Auto-kill watcher is LOADED."
    else
        warn "Auto-kill watcher NOT loaded.  →  lighten.sh watch <minutes>"
    fi
}

# ── kill emulators / simulators ─────────────────────────────────────────────
cmd_kill_emulators() {
    hr "KILL EMULATORS / SIMULATORS"
    if ! emu_running; then
        ok "Nothing to kill — no emulator or simulator running."
        return 0
    fi
    local pids; pids=$(emu_targets | tr '\n' ' ')
    b "  Targets: $pids"
    if ! confirm "Force-quit these processes?"; then warn "Aborted."; return 1; fi

    # Graceful TERM
    pkill -TERM -x MuMuEmulator       2>/dev/null
    pkill -TERM -x MuMuPlayer         2>/dev/null
    pkill -TERM -x MuMuEmulatorGlue   2>/dev/null
    pkill -TERM -x Simulator          2>/dev/null
    pkill -TERM -x SimulatorTrampoline 2>/dev/null
    pkill -TERM -f "launchd_sim"      2>/dev/null
    sleep 2

    # Force survivors
    pkill -KILL -x MuMuEmulator       2>/dev/null
    pkill -KILL -x MuMuPlayer         2>/dev/null
    pkill -KILL -x MuMuEmulatorGlue   2>/dev/null
    pkill -KILL -x Simulator          2>/dev/null
    pkill -KILL -x SimulatorTrampoline 2>/dev/null
    pkill -KILL -f "launchd_sim"      2>/dev/null
    sleep 1

    if emu_running; then
        err "Survivors: $(emu_targets | tr '\n' ' ')"
        return 1
    fi
    ok "All emulators / simulators are gone."
    # Clear idle-since state so next launch starts fresh
    rm -f "$LOG_DIR/MuMu.idle_since" "$LOG_DIR/Simulator.idle_since" 2>/dev/null
}

# ── purge inactive memory ──────────────────────────────────────────────────
cmd_purge() {
    hr "PURGE INACTIVE MEMORY (sudo)"
    warn "Requires sudo — will prompt for password."
    if ! confirm "Run 'sudo purge'?"; then warn "Aborted."; return 1; fi
    if sudo -v 2>/dev/null && sudo purge; then
        ok "Inactive memory cleared. Swap usage will drop over the next minute."
    else
        err "purge failed."
        return 1
    fi
}

# ── cleanup (DMGs + gentle) ────────────────────────────────────────────────
cmd_cleanup() {
    hr "CLEANUP"
    local stale
    stale=$(hdiutil info 2>/dev/null | awk '/image-path/{p=$3} /image-type/{if(p !~ /\/System\/Library\/AssetsV2/) print p; p=""}')
    if [[ -n "$stale" ]]; then
        echo "  User DMGs:"
        echo "$stale" | sed 's/^/    /'
        if confirm "Unmount these?"; then
            echo "$stale" | while read -r img; do
                [[ -z "$img" ]] && continue
                local dev; dev=$(hdiutil info 2>/dev/null | awk -v i="$img" '$0 ~ i{found=1} found && /dev-entry/{print $1; exit}')
                if [[ -n "$dev" ]]; then
                    if hdiutil detach "$dev" 2>/dev/null; then ok "unmounted $img"
                    else warn "could not unmount $img"; fi
                fi
            done
        else
            warn "Skipped DMG unmount."
        fi
    else
        ok "No user DMGs mounted."
    fi

    local swap_mb; swap_mb=$(swap_used_mb)
    if [[ "${swap_mb:-0}" -ge 2000 ]]; then
        warn "Swap is ${swap_mb} MB. lighten.sh purge helps; REBOOT fully clears it."
    fi
    ok "Cleanup done. (Did not touch Little Snitch, AiDente, node, Electron.)"
}

# ── write watcher script ──────────────────────────────────────────────────
write_watcher_script() {
    mkdir -p "$LOG_DIR"
    cat > "$WATCH_SCRIPT" <<'WATCH_EOF'
#!/usr/bin/env bash
# ram_guardian_watch.sh — invoked by launchd every ~5 minutes.
# Kills MuMu / iOS Simulator if it has been non-frontmost AND using < 2% CPU
# for at least IDLE_MIN minutes.
set -u
IDLE_MIN="${1:-30}"
STATE_DIR="$HOME/.workbuddy-ai/ram-guardian"
mkdir -p "$STATE_DIR"

frontmost_app() {
    osascript -e 'tell application "System Events" to name of (first application process whose frontmost is true)' 2>/dev/null
}
proc_cpu() { ps -p "$1" -o %cpu= 2>/dev/null | awk '{print $1+0}'; }

mark_or_kill() {
    local label="$1" pid="$2" idle_min="$3"
    local cpu fm state
    cpu=$(proc_cpu "$pid")
    fm=$(frontmost_app)
    state="$STATE_DIR/${label}.idle_since"

    local is_idle=0
    awk -v c="$cpu" 'BEGIN{exit !(c+0 < 2.0)}' && { [[ -z "$fm" ]] || [[ "$fm" != *"$label"* ]]; } && is_idle=1

    if (( is_idle )); then
        if [[ ! -f "$state" ]]; then
            date +%s > "$state"
            return 1
        fi
        local since now diff_min
        since=$(cat "$state" 2>/dev/null || echo 0)
        now=$(date +%s)
        diff_min=$(( (now - since) / 60 ))
        (( diff_min >= idle_min ))
    else
        rm -f "$state"
        return 1
    fi
}

kill_target() {
    local label="$1" pattern="$2"
    local pids
    if [[ "$pattern" == "-x" ]]; then
        shift 2; pids=$(pgrep -x "$1" 2>/dev/null); label="$1"
    fi
    pids=$(pgrep -x "$label" 2>/dev/null)
    [[ -z "$pids" ]] && return 0
    for pid in $pids; do
        if mark_or_kill "$label" "$pid" "$IDLE_MIN"; then
            kill -TERM "$pid" 2>/dev/null
            sleep 2
            kill -KILL "$pid" 2>/dev/null
            rm -f "$STATE_DIR/${label}.idle_since"
            logger -t ram-guardian "Killed idle $label (PID $pid, idle >= ${IDLE_MIN}m)"
        fi
    done
}

# MuMu
for proc in MuMuEmulator MuMuPlayer; do
    pids=$(pgrep -x "$proc" 2>/dev/null)
    [[ -z "$pids" ]] && continue
    for pid in $pids; do
        if mark_or_kill "MuMu" "$pid" "$IDLE_MIN"; then
            kill -TERM "$pid" 2>/dev/null
            sleep 2
            kill -KILL "$pid" 2>/dev/null
            rm -f "$STATE_DIR/MuMu.idle_since"
            logger -t ram-guardian "Killed idle MuMu (PID $pid, idle >= ${IDLE_MIN}m)"
        fi
    done
done

# iOS Simulator
for proc in Simulator SimulatorTrampoline; do
    pids=$(pgrep -x "$proc" 2>/dev/null)
    [[ -z "$pids" ]] && continue
    for pid in $pids; do
        if mark_or_kill "Simulator" "$pid" "$IDLE_MIN"; then
            kill -TERM "$pid" 2>/dev/null
            sleep 2
            kill -KILL "$pid" 2>/dev/null
            rm -f "$STATE_DIR/Simulator.idle_since"
            logger -t ram-guardian "Killed idle Simulator (PID $pid, idle >= ${IDLE_MIN}m)"
        fi
    done
done
WATCH_EOF
    chmod +x "$WATCH_SCRIPT"
}

write_plist() {
    local idle="$1"
    cat > "$PLIST" <<PLIST_EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>${LABEL}</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>${WATCH_SCRIPT}</string>
        <string>${idle}</string>
    </array>
    <key>StartInterval</key>
    <integer>${WATCH_INTERVAL_SEC}</integer>
    <key>RunAtLoad</key>
    <false/>
    <key>StandardOutPath</key>
    <string>${LOG_DIR}/watch.out.log</string>
    <key>StandardErrorPath</key>
    <string>${LOG_DIR}/watch.err.log</string>
</dict>
</plist>
PLIST_EOF
}

cmd_watch() {
    local idle="${1:-$DEFAULT_IDLE_MIN}"
    if ! [[ "$idle" =~ ^[0-9]+$ ]] || (( idle < 5 )); then
        err "Idle threshold must be >= 5 minutes. Got: '$idle'"; return 1
    fi
    hr "INSTALL AUTO-KILL WATCHER"
    b "  Will kill MuMu / iOS Simulator after ${idle} minutes of being"
    b "  non-frontmost AND using < 2% CPU."
    b "  Checks every $((WATCH_INTERVAL_SEC/60)) minutes."
    warn "You can uninstall anytime with:  lighten.sh unwatch"
    if ! confirm "Install + load launchd agent?"; then warn "Aborted."; return 1; fi

    mkdir -p "$LOG_DIR"
    write_watcher_script "$idle"
    write_plist "$idle"

    launchctl unload "$PLIST" 2>/dev/null
    if launchctl load "$PLIST" 2>&1 | grep -v "^$"; then :; fi
    sleep 1
    if launchctl list 2>/dev/null | grep -q "$LABEL"; then
        ok "Loaded. RAM Guardian is active."
    else
        warn "Loaded but not listed — it may still run. Check log: tail -f $LOG_DIR/watch.out.log"
    fi
}

cmd_unwatch() {
    hr "REMOVE AUTO-KILL WATCHER"
    if [[ -f "$PLIST" ]]; then
        launchctl unload "$PLIST" 2>/dev/null
        rm -f "$PLIST"
        ok "Launchd agent removed."
    else
        ok "Not installed."
    fi
    if [[ -f "$WATCH_SCRIPT" ]]; then
        rm -f "$WATCH_SCRIPT"
        ok "Watcher script removed."
    fi
}

cmd_all() {
    hr "FULL RELIEF: kill-emulators + cleanup + purge"
    confirm "Run all three steps?" || { warn "Aborted."; return 1; }
    cmd_kill_emulators || true
    cmd_cleanup         || true
    cmd_purge           || true
    ok "Full relief complete. Reboot recommended to fully clear swap."
}

cmd_help() {
    sed -n '2,/^set -u/p' "$0" | sed 's/^# \{0,1\}//'
}

case "${1:-help}" in
    status)          cmd_status ;;
    kill-emulators)  cmd_kill_emulators ;;
    purge)           cmd_purge ;;
    cleanup)         cmd_cleanup ;;
    watch)           cmd_watch "${2:-}" ;;
    unwatch)         cmd_unwatch ;;
    all)             cmd_all ;;
    help|-h|--help)  cmd_help ;;
    *)               err "Unknown: $1"; cmd_help; exit 1 ;;
esac