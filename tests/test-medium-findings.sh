#!/usr/bin/env bash
# ============================================================
#  Medium-finding acceptance tests (Phase A)
#  Run: bash tests/test-medium-findings.sh
#  Exit 0 = all pass; non-zero = failures.
# ============================================================

set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS=0
FAIL=0
SKIP=0

ok()   { PASS=$((PASS+1)); printf "  PASS  %s\n" "$1"; }
bad()  { FAIL=$((FAIL+1)); printf "  FAIL  %s\n" "$1"; }
skip() { SKIP=$((SKIP+1)); printf "  SKIP  %s\n" "$1"; }

# ---------- MED-01: documented profiles must exist ----------
med01() {
    local missing=0 name
    # Profiles referenced in README tables / MEMORY-GUIDE
    for name in \
        macbook-air-m1 \
        macbook-pro-13-m1 \
        macbook-pro-14-m1pro \
        macbook-pro-16-m1max \
        imac-24-m1 \
        external-2k-165hz \
        generic-hidpi
    do
        if [ ! -f "$ROOT/display-profiles/${name}.sh" ]; then
            bad "med01 missing file display-profiles/${name}.sh"
            missing=1
        fi
    done
    # Phantom names must NOT appear as if they ship
    if grep -E '`mac-mini-m1`|mac-mini-m1\.sh|`external-4k-60hz`|external-4k-60hz\.sh|external-1080p-144hz' \
        "$ROOT/README.md" "$ROOT/display-profiles/README.md" "$ROOT/docs/MEMORY-GUIDE.md" 2>/dev/null \
        | grep -vq '^Binary'; then
        # Allow historical mentions only if marked missing — we require zero hits
        if grep -nE 'mac-mini-m1|external-4k-60hz|external-1080p-144hz' \
            "$ROOT/README.md" "$ROOT/display-profiles/README.md" "$ROOT/docs/MEMORY-GUIDE.md" 2>/dev/null; then
            bad "med01 docs still advertise missing profiles"
            missing=1
        fi
    fi
    [ "$missing" -eq 0 ] && ok "med01 documented profiles exist and phantoms removed"
}

# ---------- MED-02: no false Siri/Handoff/AirDrop claims ----------
med02() {
    local hit=0
    # Old marketing bullets that asserted these were turned off
    if grep -qiE '❌[[:space:]]*Siri|Siri & Dictation background|Handoff/Continuity background|AirDrop background scanning' \
        "$ROOT/README.md"; then
        bad "med02 README still claims Siri/Handoff/AirDrop are disabled"
        hit=1
    fi
    # PRIVACY-GUIDE must not document unimplemented keys as applied
    if grep -q 'com.apple.assistant.support' "$ROOT/docs/PRIVACY-GUIDE.md" \
        || grep -q 'com.apple.NetworkBrowser' "$ROOT/docs/PRIVACY-GUIDE.md"; then
        if ! grep -qE 'assistant\.support|NetworkBrowser|useractivityd' "$ROOT/scripts/02-disable-tracking.sh"; then
            bad "med02 PRIVACY-GUIDE documents keys not written by 02-disable-tracking.sh"
            hit=1
        fi
    fi
    [ "$hit" -eq 0 ] && ok "med02 privacy claims match script"
}

# ---------- MED-03: vm_set verifies round-trip ----------
med03() {
    # shellcheck source=scripts/lib/vm-json.sh
    local tmp dir
    dir=$(mktemp -d)
    VM_JSON="$dir/vm.json"
    cat > "$VM_JSON" <<'JSON'
{
  "vmMemoryOfMB": 4096,
  "vmCpuCount": 4,
  "gpuFastMathEnable": false
}
JSON
    # shellcheck disable=SC1091
    source "$ROOT/scripts/lib/vm-json.sh"
    if ! vm_set vmMemoryOfMB 3072; then
        bad "med03 vm_set should succeed on well-formed JSON"
        rm -rf "$dir"
        return
    fi
    if [ "$(vm_get vmMemoryOfMB)" != "3072" ]; then
        bad "med03 read-back mismatch after vm_set"
        rm -rf "$dir"
        return
    fi
    if ! vm_set_bool gpuFastMathEnable true; then
        bad "med03 vm_set_bool should succeed"
        rm -rf "$dir"
        return
    fi
    # Corrupt key so sed cannot match a number — verification must fail
    echo '{"vmMemoryOfMB": "not-a-number"}' > "$VM_JSON"
    if vm_set vmMemoryOfMB 2048 2>/dev/null; then
        bad "med03 vm_set should fail when value cannot be written"
        rm -rf "$dir"
        return
    fi
    # Gaming / BGMI scripts must source the lib (or define verifying helpers)
    if ! grep -q 'scripts/lib/vm-json.sh\|vm-json.sh' "$ROOT/scripts/07-gaming-mode.sh"; then
        bad "med03 07-gaming-mode.sh does not source vm-json.sh"
        rm -rf "$dir"
        return
    fi
    ok "med03 vm_set round-trip verification works"
    rm -rf "$dir"
}

# ---------- MED-04: page size not hard-coded as 16384 alone ----------
med04() {
    if grep -nE 'Pages free.*16384|NF\*16384' "$ROOT/scripts/07-gaming-mode.sh" | grep -v 'page_size\|PAGE\|arm64'; then
        # Allow only if preceded by arch detection in same function — require helper
        :
    fi
    if grep -E 'int\(\$NF\*16384' "$ROOT/scripts/07-gaming-mode.sh"; then
        bad "med04 07-gaming-mode.sh still hardcodes 16384 page size in free-RAM calc"
        return
    fi
    if ! grep -qE 'page_size|PAGE=.*16384|uname -m' "$ROOT/scripts/07-gaming-mode.sh"; then
        bad "med04 07-gaming-mode.sh missing arch-aware page size"
        return
    fi
    ok "med04 gaming-mode uses arch-aware page size"
}

# ---------- MED-05: undo covers ram guardians; 11 confirms kills ----------
med05() {
    local hit=0
    if ! grep -q 'com.ramguardian\|com.workbuddy.ram-guardian' "$ROOT/scripts/undo-restore.sh"; then
        bad "med05 undo-restore.sh missing ram-guardian agent cleanup"
        hit=1
    fi
    if ! grep -qE 'confirm|read .*\[y/N\]|Type .yes.|Force-quit' "$ROOT/scripts/11-ramclean.command"; then
        bad "med05 11-ramclean.command missing kill confirmation"
        hit=1
    fi
    [ "$hit" -eq 0 ] && ok "med05 undo + kill confirmation present"
}

# ---------- MED-06: unload failure is reported ----------
med06() {
    if ! grep -A5 'launchctl unload' "$ROOT/scripts/02-disable-tracking.sh" | grep -qE 'warn|failed|could not|Unsupported|!'; then
        # Need explicit failure path, not only && ok
        if grep -q 'launchctl unload -w .*2>/dev/null && ok' "$ROOT/scripts/02-disable-tracking.sh"; then
            bad "med06 unload still swallows failures with && ok only"
            return
        fi
    fi
    if ! grep -q 'launchctl unload' "$ROOT/scripts/02-disable-tracking.sh"; then
        bad "med06 no launchctl unload in privacy script"
        return
    fi
    if ! grep -qiE 'unload_rc|could not unload' "$ROOT/scripts/02-disable-tracking.sh"; then
        bad "med06 no explicit unload failure messaging"
        return
    fi
    ok "med06 privacy script reports unload failures"
}

# ---------- MED-07: GUI Privacy uses quoted form ----------
med07() {
    # The Privacy branch must use quoted form of the script path
    if ! grep -A2 'Privacy' "$ROOT/install.sh" | grep -q 'quoted form'; then
        # Broader: within make_gui, privacy line
        if grep -n '02-disable-tracking' "$ROOT/install.sh" | grep -v 'quoted form'; then
            if grep 'bash " & sd & "/scripts/02-disable-tracking' "$ROOT/install.sh"; then
                bad "med07 Privacy GUI path still concatenates sd without quoted form"
                return
            fi
        fi
    fi
    if grep -E 'bash " & sd & "/scripts/02-disable-tracking' "$ROOT/install.sh"; then
        bad "med07 unquoted sd concatenation still present for Privacy"
        return
    fi
    if ! grep -q 'quoted form of (sd & "/scripts/02-disable-tracking.sh")' "$ROOT/install.sh"; then
        bad "med07 expected quoted form of privacy script path"
        return
    fi
    ok "med07 GUI Privacy path uses quoted form"
}

# ---------- MED-08: no false weekly automation claim ----------
med08() {
    if grep -iE 'automated weekly|weekly maintenance|LaunchServices rebuild — automated weekly' "$ROOT/README.md"; then
        bad "med08 README still claims automated weekly maintenance"
        return
    fi
    ok "med08 weekly automation claim removed"
}

echo ""
echo "Medium finding tests — $ROOT"
echo "────────────────────────────────────────"
med01
med02
med03
med04
med05
med06
med07
med08
echo "────────────────────────────────────────"
echo "passed=$PASS failed=$FAIL skipped=$SKIP"
[ "$FAIL" -eq 0 ]
