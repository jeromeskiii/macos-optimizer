# Remediation Report — Medium Findings (Phase A)

Source: adversarial production review (2026-12-17).  
Branch: `fix/med-remediation-phase-a`  
Scope: **Medium** severity findings only. Critical/High items are deferred (see Outstanding work).

---

## MED-01 — Documented display profiles that do not exist

**Severity:** Medium  
**Affected:** `README.md`, `display-profiles/README.md`, `docs/MEMORY-GUIDE.md`

**Impact:** Users follow docs to missing scripts (`mac-mini-m1`, `external-4k-60hz`, `external-1080p-144hz`). Failure mode is broken onboarding and eroded trust, not remote compromise.

**Root cause:** Marketing/docs tables drifted ahead of files present under `display-profiles/`.

**Recommended remediation:** Align documentation with the profiles that actually ship. Do not invent stub profiles in this pass.

**Acceptance criteria:**
- Every profile named in README / display-profiles README / MEMORY-GUIDE exists as a file under `display-profiles/`, or the name is removed.
- `tests/test-medium-findings.sh` case `med01` passes.

**Residual risk:** Contributors may reintroduce phantom names; CI/doc check should stay.

---

## MED-02 — Privacy docs claim Siri / Handoff / AirDrop changes that the script never makes

**Severity:** Medium  
**Affected:** `README.md`, `docs/PRIVACY-GUIDE.md`, `scripts/02-disable-tracking.sh`

**Impact:** Operators believe a stronger privacy posture than is applied. Misconfiguration during audits; false sense of safety.

**Root cause:** Docs describe keys (`com.apple.assistant.support`, Handoff, AirDrop) that `02-disable-tracking.sh` never writes.

**Recommended remediation:** Correct docs and README to match the script. Do not expand the script in this Medium pass (that would be a new feature).

**Acceptance criteria:**
- No claim that the toolkit disables Siri, Dictation background processes, Handoff, or AirDrop scanning unless the script implements it.
- `med02` test passes (doc/script claim audit).

**Residual risk:** Users who wanted those controls still need System Settings or a future scripted feature.

---

## MED-03 — Fragile in-place `sed` mutation of MuMu `vm.json` without verification

**Severity:** Medium  
**Affected:** `scripts/07-gaming-mode.sh`, `scripts/08-bgmi-view.sh`, `scripts/09-bgmi-stretch.sh`

**Impact:** On atypical JSON (duplicate keys, unexpected formatting), settings appear applied but values are unchanged or partially wrong → wrong RAM/CPU/framebuffer with silent “success.”

**Root cause:** Regex rewrite without a post-condition check that the key now equals the intended value.

**Recommended remediation:** Centralize get/set helpers with round-trip verification; fail loudly if the value did not stick.

**Acceptance criteria:**
- After `vm_set` / `vm_set_bool`, a read-back must equal the written value or the helper returns non-zero.
- Unit test with a fixture JSON fails when verification is removed and passes with the helper.

**Residual risk:** Nested/complex JSON schemas still unsupported; MuMu may overwrite on exit (existing documented limitation).

---

## MED-04 — Host free-RAM report in gaming mode hardcodes Apple Silicon page size

**Severity:** Medium  
**Affected:** `scripts/07-gaming-mode.sh` (status / post-apply free MB)

**Impact:** On Intel Macs, free-RAM figures are ~4× wrong → bad advice (“you have headroom” / “you’re out of RAM”).

**Root cause:** `16384` baked into `awk` while other scripts branch on `uname -m`.

**Recommended remediation:** Use the same arm64=16384 / else=4096 page-size helper as `health-check.sh` / `lag-diagnosis.sh`.

**Acceptance criteria:**
- No bare `16384` page-size assumption outside an arch branch in `07-gaming-mode.sh`.
- `med04` test passes.

**Residual risk:** `vm_stat` field layout differences across OS versions (pre-existing).

---

## MED-05 — RAM-cleaner LaunchAgents orphaned by undo; `11-ramclean` kills without confirm

**Severity:** Medium  
**Affected:** `scripts/11-ramclean.command`, `scripts/10-ram-lighten.sh`, `scripts/undo-restore.sh`

**Impact:** Idle auto-kill agents keep running after “restore”; double-click full clean force-quits emulators/simulators with no prompt → surprise process death / lost emulator state.

**Root cause:** Undo agent list predates `com.ramguardian` / `com.workbuddy.ram-guardian`; `11-ramclean.command` `kill_emu` has no confirm (unlike `10-ram-lighten.sh`).

**Recommended remediation:** Extend undo agent cleanup; require interactive confirm before kill in `11`.

**Acceptance criteria:**
- `undo-restore.sh` removes both ram-guardian labels and known watcher script paths when present.
- `11-ramclean.command` prompts before force-quit.
- `med05` test passes.

**Residual risk:** Watcher scripts written to `~/Desktop/SystemOptimize` remain a portability smell (High finding deferred).

---

## MED-06 — Privacy script reports success when `launchctl unload` fails

**Severity:** Medium  
**Affected:** `scripts/02-disable-tracking.sh`

**Impact:** On SIP-protected systems, daemons often remain loaded while the script prints `✓ Unloaded`. Operators cannot diagnose “analytics still running.”

**Root cause:** `launchctl unload -w ... 2>/dev/null && ok` swallows failure; missing file skips quietly; failed unload produces no warning.

**Recommended remediation:** Capture exit status; print `✓` only on success, `!` with reason on failure / unsupported.

**Acceptance criteria:**
- Unload path distinguishes success vs failure in output.
- `med06` test asserts failure-handling code is present (and a dry harness simulates non-zero unload).

**Residual risk:** Prefs may still be written even when daemon unload fails (by design; prefs are the durable lever).

---

## MED-07 — GUI Privacy path builds admin shell without `quoted form`

**Severity:** Medium  
**Affected:** `install.sh` (`make_gui`)

**Impact:** If the repo path contains spaces or shell metacharacters, the Privacy admin invocation breaks or (in crafted paths) risks injection into the nested `osascript`/`do shell script` chain.

**Root cause:** Privacy branch concatenates `sd` raw; other branches correctly use `quoted form of (...)`.

**Recommended remediation:** Use `quoted form` for the full script path in the Privacy branch, matching sibling actions.

**Acceptance criteria:**
- Generated AppleScript Privacy line uses `quoted form` for the tracking script path.
- `med07` test passes.

**Residual risk:** Nested `osascript -e 'do shell script ...'` remains awkward; a future refactor could call the script with administrator privileges directly.

---

## MED-08 — README claims automated weekly maintenance that is not installed

**Severity:** Medium  
**Affected:** `README.md`, `scripts/undo-restore.sh` (legacy agent names only)

**Impact:** Users expect a LaunchAgent schedule that never gets created; undo still mentions legacy weekly agent names → ownership confusion.

**Root cause:** Feature removed or never shipped; marketing line left behind.

**Recommended remediation:** Describe maintenance as on-demand only; keep legacy agent cleanup in undo for old installs.

**Acceptance criteria:**
- README does not claim weekly/automated maintenance scheduling.
- `med08` test passes.

**Residual risk:** None material for this claim.

---

## Outstanding work (out of scope for Phase A)

| ID | Severity | Topic |
|----|----------|--------|
| CRIT/HIGH | Critical/High | `CriticalUpdateInstall` off; DMG `skip-verify`; unsigned `displayplacer` download; `/Users/rupesh` hardcodes; gaming-mode unconfirmed IDE quits; incomplete system-level undo |
| — | — | HDR `--hdr-on` stub still a no-op |
| — | — | Soft ShellCheck (`continue-on-error`) |
| — | — | Unrelated local edits to `health-check.sh` / `lag-diagnosis.sh` not part of this branch commit |

---

## Validation summary

See [VALIDATION.md](VALIDATION.md).

| Suite | passed | failed | skipped | blocked |
|-------|--------|--------|---------|---------|
| `tests/test-medium-findings.sh` (post-fix) | 8 | 0 | 0 | 0 |
| `bash -n` full script set | all | 0 | 0 | 0 |

Baseline before fixes: **0 / 10 / 0 / 0** (all medium assertions failing).

### Remaining risks (post Phase A)

- Critical/High items still open (security-regressing defaults, unsigned download, personal hardcodes, unconfirmed gaming quits, incomplete system undo).
- Soft ShellCheck in CI still non-blocking.
- HDR CLI flag remains a stub.
- `08`/`09` still contain non-portable absolute paths (High; not remodeled here beyond JSON verify).
