#!/bin/bash
# RAMClean.command — double-click to free RAM / CPU
# No terminal knowledge needed. Just double-click this file.

G='\033[1;32m'; Y='\033[1;33m'; R='\033[1;31m'; C='\033[1;36m'; B='\033[1m'; N='\033[0m'
ok(){   printf "${G}  ✓ %s${N}\n" "$*"; }
warn(){ printf "${Y}  ! %s${N}\n" "$*"; }
err(){  printf "${R}  ✗ %s${N}\n" "$*"; }
sec(){ printf "\n${C}── %s ──${N}\n" "$*"; }

TOOL_DIR="$HOME/Desktop/SystemOptimize"
WATCH="$TOOL_DIR/ram_guardian_watch.sh"
PLIST="$HOME/Library/LaunchAgents/com.ramguardian.plist"
LABEL="com.ramguardian"
LOG="$HOME/.ramguardian"

mu_pids() {
    { pgrep -x MuMuEmulator; pgrep -x MuMuPlayer; pgrep -x Simulator; pgrep -f launchd_sim; } 2>/dev/null | sort -u
}

status() {
    sec "MEMORY @ $(date '+%H:%M')"
    printf "  ${B}Physical RAM :${N} %s GB\n" "$(sysctl -n hw.memsize | awk '{printf "%.1f",$1/1073741824}')"
    local sw
    sw=$(sysctl vm.swapusage | sed -n 's/.*used = \([0-9.]*\)M.*/\1/p')
    printf "  ${B}Swap used    :${N} %s MB\n" "$sw"
    if awk -v s="$sw" 'BEGIN{exit !(s+0>2000)}'; then
        err "  Swap is heavy — only REBOOT fully clears it. purge helps a little."
    else
        ok "  Swap is healthy."
    fi
}

kill_emu() {
    sec "KILL EMULATORS / SIMULATORS"
    local pids ans
    pids=$(mu_pids)
    if [[ -z "$pids" ]]; then ok "Nothing running — nothing to kill."; return; fi
    printf "  Targets: %s\n" "$pids"
    read -r -p "  Force-quit these processes? [y/N] " ans
    if [[ ! "$ans" =~ ^[Yy]$ ]]; then
        warn "Aborted — nothing killed."
        return 1
    fi
    pkill -TERM -x MuMuEmulator MuMuPlayer Simulator SimulatorTrampoline 2>/dev/null
    pkill -TERM -f launchd_sim 2>/dev/null
    sleep 2
    pkill -KILL -x MuMuEmulator MuMuPlayer Simulator SimulatorTrampoline 2>/dev/null
    pkill -KILL -f launchd_sim 2>/dev/null
    sleep 1
    if [[ -z "$(mu_pids)" ]]; then ok "All emulators / simulators closed."; else err "Some survived: $(mu_pids)"; fi
}

do_purge() {
    sec "PURGE INACTIVE MEMORY (sudo)"
    warn "Enter your password when Terminal prompts."
    if sudo -v 2>/dev/null && sudo purge; then
        ok "Inactive memory cleared."
    else
        err "purge failed (wrong password?)."
    fi
}

cleanup() {
    sec "CLEANUP STALE DISK IMAGES"
    local dmgs
    dmgs=$(hdiutil info 2>/dev/null | awk '/image-path/{p=$3} /image-type/{if(p !~ /\/System\/Library\/AssetsV2/) print p; p=""}')
    if [[ -n "$dmgs" ]]; then
        printf "  Stale DMGs:\n%s\n" "$(echo "$dmgs" | sed 's/^/    /')"
        while IFS= read -r img; do
            [[ -z "$img" ]] && continue
            local dev
            dev=$(hdiutil info 2>/dev/null | awk -v i="$img" '$0~i{f=1} f&&/dev-entry/{print $1;exit}')
            if hdiutil detach "$dev" 2>/dev/null; then ok "unmounted $img"; else warn "could not unmount $img"; fi
        done <<< "$dmgs"
    else
        ok "No stale user DMGs mounted."
    fi
}

install_watch() {
    sec "INSTALL AUTO-KILL (permanent)"
    local mins="${1:-30}"
    mkdir -p "$LOG"
    cat > "$WATCH" <<'WEO'
#!/bin/bash
# ram_guardian_watch.sh — kills idle MuMu / iOS Simulator.
IDLE_MIN="${1:-30}"
ST="$HOME/.ramguardian"
mkdir -p "$ST"
fm()  { osascript -e 'tell application "System Events" to name of (first application process whose frontmost is true)' 2>/dev/null; }
cpu() { ps -p "$1" -o %cpu= 2>/dev/null | awk '{print $1+0}'; }
mark() {
    local l="$1" p="$2" m="$3"
    local c s n f st idle=0
    c=$(cpu "$p"); f=$(fm); st="$ST/$l.idle_since"
    awk -v c="$c" 'BEGIN{exit !(c+0<2)}' && { [[ -z "$f" ]] || [[ "$f" != *"$l"* ]]; } && idle=1
    if (( idle )); then
        if [[ ! -f "$st" ]]; then date +%s > "$st"; return 1; fi
        n=$(date +%s); s=$(cat "$st" 2>/dev/null || echo 0)
        (( (n - s) / 60 >= m ))
    else
        rm -f "$st"; return 1
    fi
}
for t in MuMuEmulator MuMuPlayer Simulator SimulatorTrampoline; do
    L="MuMu"; [[ "$t" == Simulator* ]] && L="Simulator"
    for p in $(pgrep -x "$t" 2>/dev/null); do
        if mark "$L" "$p" "$IDLE_MIN"; then
            kill -TERM "$p" 2>/dev/null; sleep 2; kill -KILL "$p" 2>/dev/null
            rm -f "$ST/$L.idle_since"; logger -t ramguardian "killed idle $L pid $p"
        fi
    done
done
WEO
    chmod +x "$WATCH"
    cat > "$PLIST" <<PEOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>$LABEL</string>
<key>ProgramArguments</key><array><string>/bin/bash</string><string>$WATCH</string><string>$mins</string></array>
<key>StartInterval</key><integer>300</integer>
<key>RunAtLoad</key><false/>
<key>StandardOutPath</key><string>$LOG/watch.out.log</string>
<key>StandardErrorPath</key><string>$LOG/watch.err.log</string>
</dict></plist>
PEOF
    launchctl unload "$PLIST" 2>/dev/null
    launchctl load "$PLIST" 2>&1
    sleep 1
    if launchctl list 2>/dev/null | grep -q "$LABEL"; then
        ok "Auto-kill active. Idle emulators closed after ${mins} minutes."
    else
        warn "Loaded but not listed — check $LOG/watch.err.log"
    fi
}

remove_watch() {
    sec "REMOVE AUTO-KILL"
    launchctl unload "$PLIST" 2>/dev/null
    rm -f "$PLIST" "$WATCH"
    ok "Auto-kill removed."
}

full_clean() {
    status
    kill_emu
    do_purge
    cleanup
    status
}

while true; do
    clear
    printf "${B}RAMClean — free RAM / CPU${N}\n"
    printf "${C}=======================${N}\n"
    status
    echo ""
    printf "  ${B}1${N}) Full clean   — kill emulators + purge + cleanup\n"
    printf "  ${B}2${N}) Kill emulators only\n"
    printf "  ${B}3${N}) Purge inactive memory (sudo)\n"
    printf "  ${B}4${N}) Status only\n"
    printf "  ${B}5${N}) Install auto-kill (idle emulators auto-closed)\n"
    printf "  ${B}6${N}) Remove auto-kill\n"
    printf "  ${B}q${N}) Quit\n"
    read -p "  Pick [1]: " c
    c="${c:-1}"
    case "$c" in
        1) full_clean ;;
        2) kill_emu ;;
        3) do_purge ;;
        4) status ;;
        5) read -p "    Idle minutes before auto-kill [30]: " m; install_watch "${m:-30}" ;;
        6) remove_watch ;;
        q|Q) printf "Bye.\n"; exit 0 ;;
        *) warn "Unknown choice." ;;
    esac
    echo ""
    read -p "Press enter for menu (or type q to quit): " q
    [[ "$q" == q ]] && exit 0
done
