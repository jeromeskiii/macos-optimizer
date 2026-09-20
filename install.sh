#!/bin/bash
# ============================================================
#  macOS Optimizer — Interactive Installer
#  https://github.com/Rupeshkaadyan/macos-optimizer
# ============================================================
#  Zero dependencies. Fully reversible.
#  Usage:  bash install.sh
#          bash install.sh --gui     (creates a Desktop app)
#          bash install.sh --all     (runs everything, no menu)
# ============================================================

set -uo pipefail

# ---------- Locate ourselves ----------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPTS="$SCRIPT_DIR/scripts"

# ---------- Colors ----------
if [ -t 1 ]; then
    BOLD=$'\033[1m'; DIM=$'\033[2m'; RESET=$'\033[0m'
    RED=$'\033[31m'; GREEN=$'\033[32m'; YELLOW=$'\033[33m'
    BLUE=$'\033[34m'; MAGENTA=$'\033[35m'; CYAN=$'\033[36m'
else
    BOLD=""; DIM=""; RESET=""; RED=""; GREEN=""; YELLOW=""; BLUE=""; MAGENTA=""; CYAN=""
fi

# ---------- Helpers ----------
hr() { printf "%s\n" "${DIM}────────────────────────────────────────────────────${RESET}"; }
title() { echo ""; echo "${BOLD}${CYAN}$1${RESET}"; hr; }
ok()   { echo "  ${GREEN}✓${RESET} $1"; }
warn() { echo "  ${YELLOW}!${RESET} $1"; }
err()  { echo "  ${RED}✗${RESET} $1"; }
info() { echo "  ${DIM}$1${RESET}"; }

require_macos() {
    if [ "$(uname)" != "Darwin" ]; then
        err "This toolkit is for macOS only."
        exit 1
    fi
}

# ---------- System detection ----------
detect_system() {
    OS_VERSION=$(sw_vers -productVersion 2>/dev/null || echo "unknown")
    OS_NAME=$(sw_vers -productName 2>/dev/null || echo "macOS")
    ARCH=$(uname -m)
    MODEL=$(sysctl -n hw.model 2>/dev/null || echo "unknown")
    CHIP=$(sysctl -n mach.cpu.brand_string 2>/dev/null || echo "Apple Silicon")
    CORES=$(sysctl -n hw.ncpu 2>/dev/null || echo "?")
    RAM_GB=$(( $(sysctl -n hw.memsize 2>/dev/null || echo 8589934592) / 1073741824 ))
    DISK_FREE=$(df -h / 2>/dev/null | tail -1 | awk '{print $4}')
}

print_banner() {
    echo ""
    echo "${BOLD}${MAGENTA}  ╔══════════════════════════════════════════════════╗${RESET}"
    echo "${BOLD}${MAGENTA}  ║                                                  ║${RESET}"
    echo "${BOLD}${MAGENTA}  ║        🍎  m a c O S   O p t i m i z e r         ║${RESET}"
    echo "${BOLD}${MAGENTA}  ║                                                  ║${RESET}"
    echo "${BOLD}${MAGENTA}  ║     fast · private · beautiful · reversible      ║${RESET}"
    echo "${BOLD}${MAGENTA}  ║                                                  ║${RESET}"
    echo "${BOLD}${MAGENTA}  ╚══════════════════════════════════════════════════╝${RESET}"
    echo ""
    echo "  ${DIM}System:${RESET}  ${OS_NAME} ${OS_VERSION} (${ARCH})"
    echo "  ${DIM}Chip:${RESET}    ${CHIP} · ${CORES} cores"
    echo "  ${DIM}Memory:${RESET}  ${RAM_GB} GB"
    echo "  ${DIM}Disk:${RESET}    ${DISK_FREE} free"
    echo "  ${DIM}Model:${RESET}   ${MODEL}"
    echo ""
}

# ---------- Menu ----------
show_menu() {
    title "What would you like to do?"
    echo "  ${BOLD}1${RESET})  🚀  Run EVERYTHING (recommended for first run)"
    echo "  ${BOLD}2${RESET})  ⚡  Performance only"
    echo "  ${BOLD}3${RESET})  🔒  Privacy — disable Apple tracking ${DIM}(needs sudo)${RESET}"
    echo "  ${BOLD}4${RESET})  🖥️   Display setup ${DIM}(HiDPI / refresh rate / HDR)${RESET}"
    echo "  ${BOLD}5${RESET})  🖱️   Mouse — make it feel like a trackpad"
    echo "  ${BOLD}6${RESET})  🧠  Memory — free RAM now"
    echo "  ${BOLD}7${RESET})  🧹  Maintenance — caches & cleanup"
    echo "  ${BOLD}8${RESET})  🩺  Health check"
    echo "  ${BOLD}9${RESET})  ↩️   Undo / restore everything"
    echo "  ${BOLD}L${RESET})  🐌  Lag diagnosis ${DIM}(find out why it's slow)${RESET}"
    echo "  ${BOLD}G${RESET})  🎮  Gaming mode ${DIM}(tune MuMuPlayer / Android emulators)${RESET}"
    echo "  ${BOLD}B${RESET})  📱  BGMI view ${DIM}(iPad 4:3 stretch / standard)${RESET}"
    echo "  ${BOLD}0${RESET})  Exit"
    echo ""
}

run_script() {
    local name="$1" path="$2"
    if [ ! -f "$path" ]; then
        err "Missing: $path"
        return 1
    fi
    title "$name"
    bash "$path"
}

run_all() {
    run_script "Performance Optimization" "$SCRIPTS/01-system-optimize.sh"
    run_script "Display Setup"            "$SCRIPTS/03-display-setup.sh"
    run_script "Mouse Optimization"       "$SCRIPTS/04-mouse-optimize.sh"
    run_script "Memory Boost"             "$SCRIPTS/06-memory-boost.sh"
    run_script "Maintenance"              "$SCRIPTS/05-maintenance.sh"

    title "Almost done"
    warn "Privacy step needs sudo — run this yourself:"
    echo ""
    echo "      ${BOLD}sudo bash $SCRIPTS/02-disable-tracking.sh${RESET}"
    echo ""
    info "Reboot for all changes to take full effect."
}

# ---------- GUI app creation ----------
make_gui() {
    local app="$HOME/Desktop/macOS Optimizer.app"
    local src="$SCRIPT_DIR/.gui-source.applescript"

    cat > "$src" <<APPLESCRIPT
set sd to "$SCRIPT_DIR"
set items to {"🚀  Run EVERYTHING", "⚡  Performance only", "🔒  Privacy (sudo)", "🖥️  Display setup", "🖱️  Mouse", "🧠  Memory boost", "🧹  Maintenance", "🩺  Health check", "↩️  Undo / restore"}
set c to choose from list items with title "macOS Optimizer" with prompt "Choose an action:" default items {"🩺  Health check"}
if c is false then return
set s to item 1 of c
if s contains "EVERYTHING" then
	do shell script "bash " & quoted form of (sd & "/install.sh") & " --all"
else if s contains "Performance" then
	do shell script "bash " & quoted form of (sd & "/scripts/01-system-optimize.sh")
else if s contains "Privacy" then
	do shell script "osascript -e 'do shell script \\"bash " & sd & "/scripts/02-disable-tracking.sh\\" with administrator privileges'"
else if s contains "Display" then
	do shell script "bash " & quoted form of (sd & "/scripts/03-display-setup.sh")
else if s contains "Mouse" then
	do shell script "bash " & quoted form of (sd & "/scripts/04-mouse-optimize.sh")
else if s contains "Memory" then
	set o to do shell script "bash " & quoted form of (sd & "/scripts/06-memory-boost.sh")
	display dialog o buttons {"OK"} default button "OK" giving up after 120
else if s contains "Maintenance" then
	do shell script "bash " & quoted form of (sd & "/scripts/05-maintenance.sh")
else if s contains "Health" then
	set o to do shell script "bash " & quoted form of (sd & "/scripts/health-check.sh")
	display dialog o buttons {"OK"} default button "OK" giving up after 120
else if s contains "Undo" then
	do shell script "bash " & quoted form of (sd & "/scripts/undo-restore.sh")
end if
APPLESCRIPT

    rm -rf "$app" 2>/dev/null
    if osacompile -o "$app" "$src" 2>/dev/null; then
        rm -f "$src"
        ok "Desktop app created: $app"
    else
        rm -f "$src"
        err "Could not create GUI app (osacompile unavailable)"
    fi
}

# ---------- Main ----------
main() {
    require_macos
    detect_system

    case "${1:-}" in
        --gui)  make_gui; exit 0 ;;
        --all)  print_banner; run_all; exit 0 ;;
        --help|-h)
            echo "macOS Optimizer"
            echo "  bash install.sh         interactive menu"
            echo "  bash install.sh --all   run everything"
            echo "  bash install.sh --gui   create a Desktop app"
            exit 0 ;;
    esac

    print_banner

    while true; do
        show_menu
        read -r -p "  ${BOLD}Choose [0-9]:${RESET} " choice
        echo ""

        case "$choice" in
            1) run_all; break ;;
            2) run_script "Performance Optimization" "$SCRIPTS/01-system-optimize.sh"; break ;;
            3)
                title "Privacy — Disable Apple Tracking"
                info "This needs your password."
                sudo bash "$SCRIPTS/02-disable-tracking.sh"
                break ;;
            4) run_script "Display Setup" "$SCRIPTS/03-display-setup.sh"; break ;;
            5) run_script "Mouse Optimization" "$SCRIPTS/04-mouse-optimize.sh"; break ;;
            6) run_script "Memory Boost" "$SCRIPTS/06-memory-boost.sh"; break ;;
            7) run_script "Maintenance" "$SCRIPTS/05-maintenance.sh"; break ;;
            8) run_script "Health Check" "$SCRIPTS/health-check.sh"; break ;;
            9) run_script "Undo / Restore" "$SCRIPTS/undo-restore.sh"; break ;;
            l|L) run_script "Lag Diagnosis" "$SCRIPTS/lag-diagnosis.sh"; break ;;
            g|G) run_script "Gaming Mode" "$SCRIPTS/07-gaming-mode.sh"; break ;;
            b|B) run_script "BGMI View" "$SCRIPTS/08-bgmi-view.sh"; break ;;
            0) echo "  Bye! 👋"; exit 0 ;;
            *) warn "Please enter a number from 0-9, or L / G / B for the extra tools." ;;
        esac
    done

    echo ""
    hr
    ok "Done. Star the repo if it helped:"
    info "https://github.com/Rupeshkaadyan/macos-optimizer"
    echo ""
}

main "$@"
