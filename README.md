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
| 🖱️ **Mouse** | Make any external mouse feel like a MacBook trackpad (no acceleration + smooth scroll) |
| 🧠 **Memory** | Free RAM on demand, quit memory hogs, lower baseline footprint — vital for 8 GB Macs |
| 🧹 **Maintenance** | Cache cleanup, RAM purge, LaunchServices rebuild — automated weekly |
| 🩺 **Health Check** | One command shows disk, memory, battery, display, and what's still unoptimized |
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
│   ├── health-check.sh         ← Full system report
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
| `mac-mini-m1` | Mac mini M1 + external display |
| `external-2k-165hz` | 1440p/2K gaming monitors @ 165 Hz |
| `external-4k-60hz` | 4K monitors @ 60 Hz |
| `generic-hidpi` | Any external display |

```bash
# Example: apply the 2K 165 Hz profile
bash display-profiles/external-2k-165hz.sh
```

📖 **Full guide → [docs/DISPLAY-GUIDE.md](docs/DISPLAY-GUIDE.md)**

---

## 🖱️ Mouse → Trackpad feel

The #1 reason external mice feel "wrong" on macOS is **pointer acceleration**.
This toolkit installs [LinearMouse](https://linearmouse.app) and configures it so your
mouse moves **1:1 with your hand** and scrolls with **inertial smoothing** — just
like the built-in trackpad.

```bash
bash scripts/04-mouse-optimize.sh
```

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

## 🔒 Privacy — what gets disabled

All of these are **reversible** and **documented**:

- ❌ Diagnostic report submission to Apple
- ❌ Analytics & telemetry data collection
- ❌ Crash reporter popups
- ❌ Background auto-update checks
- ❌ Siri & Dictation background processes
- ❌ Handoff/Continuity background advertising
- ❌ AirDrop background scanning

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
