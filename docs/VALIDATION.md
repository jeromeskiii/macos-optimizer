# Validation Results — Phase A (Medium remediations)

**Branch:** `fix/med-remediation-phase-a`  
**Date:** 2026-12-17  
**Scope:** MED-01 … MED-08

---

## Commands

```bash
# Targeted (new acceptance tests)
bash tests/test-medium-findings.sh

# Full suite used for this report
fail=0
for f in install.sh scripts/*.sh scripts/lib/*.sh scripts/*.command display-profiles/*.sh tests/*.sh; do
  [ -f "$f" ] || continue
  bash -n "$f" || fail=1
done
bash tests/test-medium-findings.sh || fail=1
```

---

## Baseline (before fixes)

```
bash tests/test-medium-findings.sh
# passed=0 failed=10 skipped=0
# exit=1
```

Failures covered: med01–med08 (med02 and med05 each reported two assertion failures).

---

## After fixes — targeted tests

```
bash tests/test-medium-findings.sh
```

| Finding | Result | Notes |
|---------|--------|--------|
| MED-01 | **pass** | Phantom profiles removed from docs |
| MED-02 | **pass** | Privacy claims aligned with script |
| MED-03 | **pass** | Fixture round-trip + fail-on-corrupt JSON |
| MED-04 | **pass** | Arch-aware `page_size` / `free_ram_mb` |
| MED-05 | **pass** | Undo agents + kill confirm in `11` |
| MED-06 | **pass** | `unload_rc` + warn on failure |
| MED-07 | **pass** | Privacy GUI uses `quoted form` |
| MED-08 | **pass** | Weekly automation claim removed |

**Counts:** passed=8 / failed=0 / skipped=0 / blocked=0

---

## Full suite

| Check | passed | failed | skipped | blocked |
|-------|--------|--------|---------|---------|
| `bash -n` (install + scripts + lib + profiles + tests) | 24+ | 0 | 0 | 0 |
| `tests/test-medium-findings.sh` | 8 | 0 | 0 | 0 |

No pre-existing automated suite existed on `main` beyond CI `bash -n` + soft ShellCheck. Soft ShellCheck (`continue-on-error: true`) remains deferred (out of Medium scope).

**Regressions:** none observed in the new suite. Unrelated local edits to `health-check.sh` / `lag-diagnosis.sh` were not included in this remediation commit.

---

## Acceptance criteria checklist

| ID | Criterion met? |
|----|----------------|
| MED-01 | Yes |
| MED-02 | Yes |
| MED-03 | Yes |
| MED-04 | Yes |
| MED-05 | Yes |
| MED-06 | Yes |
| MED-07 | Yes |
| MED-08 | Yes |

---

## Remaining risks / deferred work

See [remediation-report.md](remediation-report.md) § Outstanding work.

**Assumptions:**
- Medium fixes do not address Critical/High items (critical updates, DMG verify skip, unsigned binary download, `/Users/rupesh` hardcodes, gaming-mode IDE quits).
- `launchctl unload` may still fail under SIP; the fix makes that visible rather than forcing unload success.
- BGMI scripts remain machine-specific (High); only JSON verification was hardened here.
