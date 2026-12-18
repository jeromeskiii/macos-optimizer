<div align="center">

# 🍎 macOS Optimizer

### Make your Mac fast, private, and beautiful — in one command.

**Works on Apple Silicon (M1/M2/M3/M4) & Intel Macs · macOS 13 through macOS 27 "Golden Gate"**

[![Platform](https://img.shields.io/badge/platform-macOS-black?logo=apple)](https://www.apple.com/macos/)
[![Chip](https://img.shields.io/badge/chip-Apple%20Silicon%20%7C%20Intel-blue)](https://support.apple.com/en-us/HT211814)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Shell](https://img.shields.io/badge/shell-bash-4EAA25?logo=gnu-bash)](https://www.gnu.org/software/bash/)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen)](CONTRIBUTING.md)
[![No Dependencies](https://img.shields.io/badge/dependencies-none-success)]()

</div>

---

## ⚡ What is this?

A **zero-dependency, fully reversible** toolkit that tunes your Mac for **speed, privacy, and display quality**.

No bloat. No ads. No telemetry. Just clean shell scripts you can read before you run.

Every change is documented, and **one command undoes everything**.

---

## 🚀 Quick Start

```bash
git clone https://github.com/Rupeshkaadyan/macos-optimizer.git
cd macos-optimizer
bash install.sh
```

The installer shows a menu — pick what you want, or run **everything at once**.

> **Prefer a GUI?** Run `bash install.sh --gui` to get a double-clickable app on your Desktop.

---

## 🎯 What it does

| Area | What you get |
|---|---|
| ⚡ **Performance** | Disable UI animations, speed up keyboard, kill background bloat, stop Low Power Mode throttling |
| 🔒 **Privacy** | Disable Apple analytics, telemetry, diagnostic report submission, crash popups |
| 🖥️ **Display** | HiDPI + high refresh rate profiles for **every Mac model**, plus HDR toggles |
| 🖱️ **Mouse** | Make any external mouse feel like a MacBook trackpad — 1:1 pointer, no acceleration. **Native only, installs nothing** |
| 🧠 **Memory** | Free RAM on demand, quit memory hogs, lower baseline footprint — vital for 8 GB Macs |
| 🎮 **Gaming** | Tune Android emulators (MuMuPlayer, BlueStacks) — fix the RAM over-allocation that causes in-game stutter |
| 🧹 **Maintenance** | Cache cleanup, RAM purge, LaunchServices rebuild — on demand |
| 🩺 **Health Check** | One command shows disk, memory, battery, display, and what's still unoptimized |
| 🐌 **Lag Diagnosis** | Find out *exactly* why your Mac feels slow — CPU, memory, disk I/O, or thermals |
| ↩️ **Undo** | Revert every single change back to macOS defaults |

---

## 📦 What's inside

```
macos-optimizer/
├── install.sh                  ← Start here (interactive menu)
├── scripts/
│   ├── 01-system-optimize.sh   ← UI speed & responsiveness
│   ├── 02-disable-tracking.sh  ← Privacy: kill Apple telemetry
│   ├── 03-display-setup.sh     ← HiDPI, refresh rate, HDR
│   ├── 04-mouse-optimize.sh    ← Trackpad-like mouse feel
│   ├── 05-maintenance.sh       ← Caches, purge, rebuild
│   ├── 06-memory-boost.sh      ← Free RAM now
│   ├── 07-gaming-mode.sh       ← Emulator & game tuning
│   ├── 08-bgmi-view.sh         ← iPad view / stretch, no black bars
│   ├── health-check.sh         ← Full system report
│   ├── lag-diagnosis.sh        ← Why is it slow? (read-only)
│   └── undo-restore.sh         ← Revert everything
├── display-profiles/           ← Per-model display presets
├── docs/                       ← Deep-dive guides
└── .github/workflows/          ← CI (shellcheck)
```

---

## 🖥️ Display Profiles — pick your Mac

We ship **ready-made display configs** for every common model. Each sets the
optimal HiDPI resolution, refresh rate, and scaling for that screen.

| Profile | Best for |
|---|---|
| `macbook-air-m1` | MacBook Air M1 (2560×1600) |
| `macbook-pro-13-m1` | MacBook Pro 13" M1 (2560×1600) |
| `macbook-pro-14-m1pro` | MacBook Pro 14" M1 Pro (3024×1964, 120 Hz) |
| `macbook-pro-16-m1max` | MacBook Pro 16" M1 Max (3456×2234, 120 Hz) |
| `imac-24-m1` | iMac 24" M1 (4480×2520) |
| `external-2k-165hz` | 1440p/2K gaming monitors @ 165 Hz |
| `generic-hidpi` | Any external display |

```bash
# Example: apply the 2K 165 Hz profile
bash display-profiles/external-2k-165hz.sh
```

📖 **Full guide → [docs/DISPLAY-GUIDE.md](docs/DISPLAY-GUIDE.md)**

---

## 🖱️ Mouse → Trackpad feel

The #1 reason external mice feel "wrong" on macOS is **pointer acceleration**.
The pointer speeds up the faster you move — great for a trackpad, disorienting
for a mouse.

This toolkit disables it using **only built-in macOS settings**. Nothing is
installed, no driver, no background process, no Accessibility permission.

```bash
bash scripts/04-mouse-optimize.sh
```

| What it sets | Effect |
|---|---|
| `com.apple.mouse.scaling = -1` | **Pointer acceleration off** — moves 1:1 with your hand |
| `com.apple.mouse.linear = true` | Linear pointer mapping |
| `com.apple.scrollwheel.scaling` | Scroll wheel speed (tunable) |
| `com.apple.swipescrolldirection = true` | Natural scrolling, matching the trackpad |
| `com.apple.trackpad.scaling` | Trackpad speed |

```bash
# Tune scroll speed (default 1.5, try 1.0-3.0)
bash scripts/04-mouse-optimize.sh --speed 2.5

# Revert to macOS defaults
bash scripts/04-mouse-optimize.sh --restore
```

> **Log out once** after running this — pointer acceleration is read at login.
> Alternatively: System Settings → Mouse → nudge the Tracking speed slider.

> **Honest limitation:** inertial (momentum) scrolling on a *wheel* mouse is not
> possible with native settings — that genuinely requires a third-party driver.
> Everything else here is handled natively.

**Prefer a third-party tool?** [LinearMouse](https://linearmouse.app) and
[Mos](https://mos.caldis.me) both add inertial scrolling. They're good apps —
this toolkit just doesn't need them.

---

## 🧠 8 GB Mac owners — read this

RAM on Apple Silicon is **soldered into the chip** — it cannot be upgraded.
But you *can* free up a lot:

```bash
bash scripts/06-memory-boost.sh    # free RAM now, with before/after report
```

macOS already compresses memory and swaps automatically. This toolkit adds:
on-demand purging, memory-hog detection, and a lower baseline footprint.

📖 **Full guide → [docs/MEMORY-GUIDE.md](docs/MEMORY-GUIDE.md)**

---

## 🎮 Gaming mode — Android emulators & heavy games

Android emulators (MuMuPlayer, BlueStacks, LDPlayer) grab a huge slice of RAM
and CPU by default. On an 8 GB Mac that alone causes in-game stutter.

```bash
bash scripts/07-gaming-mode.sh            # balanced — keeps macOS responsive
bash scripts/07-gaming-mode.sh --max      # maximum — frees everything
bash scripts/07-gaming-mode.sh --status   # show current VM allocation
bash scripts/07-gaming-mode.sh --off      # restore normal settings
```

**The real cause of emulator lag** — measured on an 8 GB M1 running MuMuPlayer:

| | Default | Why it hurts |
|---|---|---|
| VM RAM | **4096 MB** | Half your RAM goes to the emulator |
| VM CPU | **4 cores** | Half your cores |
| Host result | **81 MB free** | macOS swaps to disk → stutter |

With a balanced profile the same machine reports **1,179 MB free** — a 14×
improvement in headroom, with the emulator still getting 3 GB.

**What gaming mode does:**

1. Closes the emulator to edit its VM config safely (it overwrites on exit)
2. Backs up your original config to `vm.json.original`
3. Sets VM RAM, CPU count, FPS cap, and GPU fast-math
4. Quits background memory hogs (browsers, Slack, Docker…)
5. Turns off Low Power Mode and purges inactive memory
6. Sets the mouse to a gaming profile (pointer acceleration off, for precise aim)

> **Requires the emulator to be closed** when applying — that's a limitation of
> how these apps store their config, not of the script. `--off` restores your
> original settings exactly.

**Tuning tip:** 3 GB is the sweet spot on 8 GB Macs. If a specific game stutters,
try `--max` (4 GB) and close everything else. If macOS itself feels sluggish,
drop the VM lower.

---

## 📱 BGMI / PUBG Mobile — iPad view & stretch without black bars

```bash
bash scripts/08-bgmi-view.sh --ipad       # 4:3 iPad view, maximum stretch
bash scripts/08-bgmi-view.sh --standard   # back to normal 16:9
bash scripts/08-bgmi-view.sh --status     # what's active now
```

### Why changing the emulator resolution gives you black bars

Android emulators **preserve aspect ratio**. MuMuPlayer has no stretch/fill
option — its only display settings are preset resolutions and a tablet/phone
toggle. So a 4:3 framebuffer on a 16:9 screen is *always* letterboxed by the
emulator itself.

**Changing the emulator resolution alone can never remove the bars.** That's
the trap almost everyone falls into.

### The fix

Match the **macOS display resolution** to the framebuffer aspect ratio. Then
the emulator fills the screen exactly — no bars from macOS, none from the
emulator.

| View | Display | Framebuffer | Aspect | Effect |
|---|---|---|---|---|
| iPad (max stretch) | 1600x1200 @165Hz | 1600x1200 | 4:3 | Widest vertical view + strongest stretch |
| Standard | 1920x1080 @165Hz | 1920x1080 | 16:9 | Normal phone view, no stretch |

### The one step no script can do

Your monitor is 16:9. When it receives a 4:3 signal it will either stretch it
(no bars) or letterbox it (side bars).

**Monitor on-screen menu → Image → Aspect Ratio → `Full` / `Wide` / `Fill`**
(not `Aspect`, `Auto` or `1:1`).

That toggle lives in the monitor's own firmware. Until it's set, you'll still
see bars no matter what the Mac does.

### Is stretch allowed?

Stretched resolutions give a wider field of view, and some competitive games
treat that as an unfair advantage. Check your game's terms before using it in
ranked play. This script only changes display geometry — it doesn't touch the
game, its files, or its anti-cheat.

---

## 🔒 Privacy — what gets disabled

All of these are **reversible** and **documented**:

- ❌ Diagnostic report submission to Apple
- ❌ Analytics & telemetry data collection
- ❌ Crash reporter popups
- ❌ Background auto-update checks

> Siri, Handoff, and AirDrop are **not** changed by this toolkit — manage those in System Settings if desired.

```bash
sudo bash scripts/02-disable-tracking.sh
```

> Requires `sudo` because these are system-level preferences.
> Nothing is sent anywhere — the scripts are plain text. Read them first.

📖 **Full guide → [docs/PRIVACY-GUIDE.md](docs/PRIVACY-GUIDE.md)**

---

## ↩️ Undo everything

Changed your mind? One command:

```bash
bash scripts/undo-restore.sh
```

It reverts every setting, removes background agents, and tells you the
few `sudo` commands needed to restore system-level changes.

---

## 🐌 "My Mac feels slow" — diagnose it first

Don't guess. Run this **read-only** report and it tells you which of the four
usual suspects is actually your bottleneck:

```bash
bash scripts/lag-diagnosis.sh
```

It checks:

| # | Check | What it tells you |
|---|---|---|
| 1 | **CPU load** | Is the CPU oversubscribed, or does it have headroom? |
| 2 | **Memory pressure** | Free/active/inactive/wired RAM, compressor churn, swap-ins |
| 3 | **Thermal throttling** | Is the CPU being slowed down to manage heat? |
| 4 | **Disk space** | Is the disk too full for swap and caches to work? |
| 5 | **Disk I/O** | Live throughput — heavy I/O alone causes visible lag |
| 6 | **Top memory consumers** | Per-app footprints via Apple's `footprint` tool |
| 7 | **Power assertions** | What's keeping your Mac awake (Caffeinated, Amphetamine…) |
| 8 | **Low Power Mode** | Is macOS throttling the CPU on purpose? |
| 9 | **Spotlight** | Is indexing eating your disk? |

Then it prints a **plain-English verdict** and a prioritised fix list.

```bash
# Machine-readable, for scripts and dashboards:
bash scripts/lag-diagnosis.sh --json
```

> **Key insight:** if CPU is idle but things still feel slow, the bottleneck is
> almost always **memory pressure** (apps being compressed/swapped) or **disk I/O** —
> not the CPU. This script tells the difference.

📖 **Full guide → [docs/LAG-GUIDE.md](docs/LAG-GUIDE.md)**

---

## 🩺 Check your status anytime

```bash
bash scripts/health-check.sh
```

Shows disk, memory, battery, display, power mode, and a ✓/✗ checklist of
what's optimized.

---

## ⚙️ Requirements

- macOS 13 (Ventura) or newer — tested through **macOS 27 "Golden Gate"**
- Apple Silicon or Intel
- No dependencies — pure `bash` + built-in macOS tools
- `sudo` only for privacy & power-management steps

---

## 🛡️ Safety

- **Everything is reversible** — `undo-restore.sh` reverts all changes
- **No binaries from unknown sources** — scripts are readable text
- **No data leaves your Mac** — nothing phones home
- **Idempotent** — safe to run repeatedly
- **Backs off gracefully** — skips anything unsupported on your macOS version

> Always read a script before running it with `sudo`. That's good practice for *any* repo.

### Verify (Phase A medium remediations)

```bash
bash tests/test-medium-findings.sh
```

What that gate covers: docs match shipped display profiles; privacy docs match
`02-disable-tracking.sh`; MuMu `vm.json` writes are verified; gaming-mode RAM
math is arch-aware; undo removes ram-guardian agents; privacy unload failures
are reported; GUI Privacy paths are quoted; maintenance is on-demand only.

Details: [docs/remediation-report.md](docs/remediation-report.md) ·
[docs/VALIDATION.md](docs/VALIDATION.md).

---

## 🤝 Contributing

Found a better setting? Have a display profile for your Mac? PRs are welcome!

See **[CONTRIBUTING.md](CONTRIBUTING.md)** for how to add a display profile
or a new optimization.

---

## 📄 License

[MIT](LICENSE) — free to use, modify, and share.

---

<div align="center">

**If this saved you time, give it a ⭐ — it helps others find it.**

Made with care for the Mac community.

</div>
