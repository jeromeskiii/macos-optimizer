# 🐌 The Lag Guide — why your Mac feels slow and how to fix it

> Companion to `scripts/lag-diagnosis.sh`. Run that first — it tells you which
> of these applies to *you*.

---

## The four bottlenecks

Every lag problem comes down to one of four things. The trick is knowing which.

| Bottleneck | Tell-tale sign | CPU idle? |
|---|---|---|
| **CPU** | Fan spins up, `top` shows a process at 100%+ | No — CPU is pegged |
| **Memory pressure** | App switching stalls, beachballs, disk light flickers | Yes — CPU looks fine |
| **Disk I/O** | Everything is sluggish *and* the disk is busy | Yes — CPU looks fine |
| **Thermal throttling** | Fast when cool, slow after 10 minutes of load | N/A |

**The most common mistake** is assuming lag means "CPU is slow". On modern Macs
it usually doesn't. If your CPU is 60–80% idle and things still feel slow, look
at memory and disk.

---

## 1. Memory pressure — the #1 cause on 8 GB Macs

### How to read it

```bash
sysctl kern.memorystatus_vm_pressure_level
```

| Value | Meaning |
|---|---|
| `1` | **NORMAL** — plenty of headroom |
| `2` | **WARNING** — macOS is compressing and/or swapping |
| `4` | **CRITICAL** — thrashing; expect severe lag |

Also check swap:

```bash
sysctl vm.swapusage
```

If `used` is more than ~25% of your total RAM, you're in trouble.

### Why it causes lag

macOS never lets RAM sit idle. When it runs out it does two things:

1. **Compression** — squeezes inactive pages so more fits in RAM.
   Costs CPU, but it's fast.
2. **Swap** — writes pages to your SSD.
   Reading them back is *thousands of times slower* than RAM.

When you switch to an app that was swapped out, macOS has to read it back from
disk before it can respond. That delay is the lag you feel.

You can see the churn in `vm_stat`:

- `Compressions` / `Decompressions` — millions is normal; hundreds of millions means chronic oversubscription
- `Swapins` — over a million means apps are constantly being pulled back from SSD

### What actually helps

**Real fixes:**

- Quit apps you're not using — especially **Electron apps** (VS Code, Slack,
  Discord, Notion, Figma, Chrome). Each one is a browser with its own memory bill.
- **Reboot** if uptime is long. This clears swap and resets the compressor —
  often the single biggest improvement.
- Reduce display scaling. A HiDPI framebuffer can cost **300–400 MB of wired
  (unfreeable) RAM**. See [DISPLAY-GUIDE.md](DISPLAY-GUIDE.md).
- Reduce browser tabs. Each tab is a process.

**What does NOT help:**

- ❌ **"RAM cleaner" apps** — they call `purge`, which just evicts useful caches.
  macOS refills them immediately. Net effect: zero, plus disk churn.
- ❌ **Disabling swap** — this makes things *worse*. Swap is a safety valve;
  without it you get hard out-of-memory kills.
- ❌ **Wishing for more RAM** — on Apple Silicon, RAM is soldered into the SoC.
  It cannot be upgraded. Plan your workflow around what you have.

### A note on `purge`

`sudo purge` forces macOS to drop inactive memory and disk caches. It feels good
in the "before/after free RAM" number, but:

- It only helps **momentarily** — caches refill within minutes.
- It **costs** you: those caches were making your apps fast.

Use it when you're about to do something memory-intensive (launching a game, a
big export). Don't run it every 5 minutes and expect a faster Mac.

---

## 2. Disk I/O — the hidden cause

If CPU is idle and memory is fine but everything still stutters, check disk.

```bash
iostat -c 2 -w 1
```

Look at the `MB/s` column for `disk0`:

| MB/s | Meaning |
|---|---|
| 0–20 | Idle — not your problem |
| 20–100 | Busy, probably fine |
| 100+ | **Heavy** — this alone causes visible lag |

### Common culprits

- **Spotlight reindexing** — check with `mdutil -s /`. After a big file change,
  or if you just re-enabled indexing, `mds`/`mds_stores` will hammer the disk
  for a while. Let it finish; don't fight it.
- **iCloud / Photos sync** — `bird`, `cloudd`, `photolibraryd`. First sync after
  a fresh install can run for hours.
- **Time Machine backup** — check with `tmutil status`.
- **Swap thrashing** — see section 1. This shows as high `Pageins` in `vm_stat`.

### What helps

- Let indexing and sync **finish** — they're one-time costs.
- Free up disk space. Below 10% free, swap and caches have nowhere to go.
- If it's swap thrashing, fix the memory problem (section 1) — that's the root cause.

---

## 3. CPU — less common than you'd think

```bash
uptime
```

Compare the 1-minute load average to your core count:

```bash
sysctl -n hw.ncpu
```

| Load vs cores | Meaning |
|---|---|
| Load < cores | CPU has headroom |
| Load ≈ cores | Fully utilised, expect some slowdown |
| Load > cores | Oversubscribed |

> **Important caveat:** on macOS the load average includes processes in
> *uninterruptible wait* — usually blocked on disk I/O. So you can see a load of
> 20 on an 8-core machine while the CPU is 70% idle. That means **I/O wait**, not
> CPU starvation. Check `iostat` before blaming the CPU.

### What helps

- Find the hog: Activity Monitor → CPU tab → sort by `%CPU`.
- Common offenders: a runaway Electron renderer, a browser tab with a heavy
  animation, `mdworker` indexing, a stuck Xcode build.

---

## 4. Thermal throttling

```bash
pmset -g therm
```

If it reports "No thermal warning level has been recorded", you're fine.

If it shows throttling, your CPU is being slowed to manage heat:

- Improve airflow — hard surfaces, don't block the vents.
- Clean the fans (compressed air) on older Intel Macs.
- Reduce sustained heavy loads.
- On Apple Silicon this is rare — the chips run cool. If you see it, something
  is genuinely pegging the CPU.

---

## 5. Other things that masquerade as lag

### Low Power Mode

```bash
pmset -g | grep lowpowermode
```

If it's `1`, macOS is deliberately throttling the CPU. On a MacBook on battery
that's intentional; on AC power it's usually unwanted.

```bash
sudo pmset -c lowpowermode 0
```

### Keep-awake utilities

```bash
pmset -g assertions
```

Look for `PreventUserIdleDisplaySleep` held by something like **Caffeinated**,
**Amphetamine**, or a presentation tool. These block idle maintenance, so macOS
never gets a quiet moment to compact memory and clean up.

### Accessibility settings that cost performance

If **Reduce Motion** and **Reduce Transparency** are OFF, macOS animates
everything. Turning them on makes the whole UI feel snappier on modest hardware.

`System Settings → Accessibility → Display → Reduce motion`

### Spotlight indexing disabled

Ironically, *disabling* Spotlight improves performance but breaks search. If
`mdutil -s /` says "Indexing disabled" and you want search back:

```bash
sudo mdutil -i on /
```

---

## Quick reference

```bash
# The full diagnostic
bash scripts/lag-diagnosis.sh

# Individual checks
sysctl kern.memorystatus_vm_pressure_level   # memory pressure
sysctl vm.swapusage                          # swap
vm_stat                                      # detailed memory
iostat -c 2 -w 1                             # disk + CPU
uptime                                       # load average
pmset -g therm                               # thermal
pmset -g assertions                          # what's awake
pmset -g | grep lowpowermode                 # throttling
mdutil -s /                                  # spotlight
df -h /                                      # disk space
```

---

## The honest summary

On a Mac with plenty of RAM and an SSD, lag is usually **not** the CPU.

- **8 GB Mac** → it's almost always memory pressure. Quit Electron apps, reboot
  regularly, and accept that you can't keep everything open at once.
- **16 GB+ Mac** → look at disk I/O (indexing, sync, backups) or a specific
  runaway process.
- **Intel Mac** → also consider thermal throttling and an ageing SSD.

No script can give you more RAM. What a script *can* do is tell you the truth
about where your bottleneck is — so you stop guessing and fix the right thing.
