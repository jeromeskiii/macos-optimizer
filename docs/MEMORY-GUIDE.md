# 🧠 Memory Guide — getting the most from 8 GB

> **The hard truth:** on Apple Silicon, RAM is **soldered into the SoC**.
> It cannot be upgraded. No software adds real RAM.
> But you can free up a surprising amount.

---

## What macOS already does for you

| Mechanism | What it does |
|---|---|
| **Memory compression** | Compresses idle memory. Typical saving: **~2 GB** |
| **Swap** | Uses SSD as overflow when RAM fills |
| **App Nap** | Slows background apps |
| **Purgeable memory** | Reclaims caches under pressure |

So the system is already squeezing hard. Your job is to give it less to squeeze.

---

## Check your pressure

```bash
bash scripts/health-check.sh
```

| Pressure | Meaning |
|---|---|
| 🟢 NORMAL | Plenty of headroom |
| 🟡 WARNING | Getting tight — quit something |
| 🔴 CRITICAL | Act now — close apps |

You can also see it live in **Activity Monitor → Memory** tab (bottom graph).

---

## Free RAM right now

```bash
bash scripts/06-memory-boost.sh      # partial
sudo bash scripts/06-memory-boost.sh # full effect
```

This purges inactive memory and clears caches, with a before/after report.

---

## Permanent savings (biggest wins first)

### 1. Quit heavy apps — up to 4 GB

| App | Typical RAM |
|---|---|
| Android emulators (BlueStacks, MuMu, Genymotion) | 2–4 GB |
| Docker Desktop | 1–2 GB |
| Browsers (each, with tabs) | 1–2 GB |
| Slack / Discord | 0.5–1 GB |
| Xcode + Simulator | 1–3 GB |
| Adobe apps | 1–3 GB |

**Rule of thumb:** on 8 GB, run **one** heavy app at a time.

### 2. Enable browser Memory Saver — 500 MB–1.5 GB

- **Chrome:** Settings → Performance → *Memory Saver* → ON
- **Brave:** Settings → System → *Memory Saver* → ON
- **Edge:** Settings → System → *Sleeping tabs* → ON

This discards inactive tabs and reloads them when you click back.

### 3. Reduce baseline footprint — 300–800 MB

```bash
bash scripts/06-memory-boost.sh
```

Already included: Dock recents off, magnification off, widgets off.

### 4. Use Safari for light browsing

Safari uses noticeably less RAM than Chromium browsers on macOS,
especially for a few tabs.

### 5. Avoid these RAM traps

- **Electron apps** (Slack, Discord, VS Code, Notion) each bundle a browser
- **Menu-bar utilities** — 10 of them can add up to 500 MB
- **Multiple browsers open at once** — pick one

---

## The HiDPI trade-off

If your display runs **HiDPI** (e.g. 1920×1080 HiDPI on a 4K panel), macOS
renders a **3840×2160 framebuffer** — that's ~4× the pixels, and it's *wired*
memory (never freed).

Switching to native resolution frees memory but makes the UI less sharp.

```bash
# HiDPI (sharp, more RAM) — use a profile that exists for your display
bash display-profiles/external-2k-165hz.sh
# or: bash display-profiles/generic-hidpi.sh

# Native (less sharp, less RAM)
./bin/displayplacer "id:<your-id> res:3840x2160 hz:60 scaling:off"
```

Your call — it's a real trade-off, not a free win.

---

## What NOT to do

| ❌ Don't | Why |
|---|---|
| Install "RAM cleaner" apps | They fight macOS's own memory manager and slow you down |
| Run `purge` in a loop | Pointless — macOS refills caches immediately |
| Disable swap | Can cause hard crashes / OOM kills |
| Use `sudo` memory "optimizers" from random sites | Dangerous, often malware |

macOS memory management is genuinely good. Work **with** it, not against it.

---

## Quick reference

```bash
# See pressure
sysctl kern.memorystatus_vm_pressure_level   # 1=normal 2=warning 4=critical

# See swap
sysctl vm.swapusage

# See detail
vm_stat

# Free memory
sudo purge

# Top memory users
top -o mem -n 10
```

---

## Bottom line

On 8 GB you'll always be somewhat constrained. The realistic path:

1. **Run one heavy app at a time**
2. **Enable browser Memory Saver**
3. **Run `06-memory-boost.sh` when it feels sluggish**
4. **Consider native resolution if you need the headroom**

That's the honest ceiling. No tool can beat physics.
