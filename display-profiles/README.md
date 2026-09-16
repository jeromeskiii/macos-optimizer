# 🖥️ Display Profiles

Ready-made display configurations for common Mac models and external monitors.

Each profile sets the **optimal HiDPI resolution, refresh rate, and scaling**
for that screen — so you get a sharp, smooth image without guesswork.

---

## Usage

```bash
# Apply a profile
bash display-profiles/external-2k-165hz.sh

# Or list all profiles with your current display info
bash display-profiles/apply.sh
```

> Profiles use [`displayplacer`](https://github.com/jakehilborn/displayplacer),
> which the scripts download automatically on first run.

---

## Available profiles

| File | Target | Resolution | Refresh |
|---|---|---|---|
| `macbook-air-m1.sh` | MacBook Air M1 | 1440×900 HiDPI | 60 Hz |
| `macbook-pro-13-m1.sh` | MacBook Pro 13" M1 | 1440×900 HiDPI | 60 Hz |
| `macbook-pro-14-m1pro.sh` | MacBook Pro 14" M1 Pro | 1512×982 HiDPI | 120 Hz |
| `macbook-pro-16-m1max.sh` | MacBook Pro 16" M1 Max | 1728×1117 HiDPI | 120 Hz |
| `imac-24-m1.sh` | iMac 24" M1 | 2240×1260 HiDPI | 60 Hz |
| `external-2k-165hz.sh` | 1440p / 2K gaming monitor | 1920×1080 HiDPI | 165 Hz |
| `external-4k-60hz.sh` | 4K monitor | 1920×1080 HiDPI | 60 Hz |
| `external-1080p-144hz.sh` | 1080p high-refresh monitor | native | 144 Hz |
| `generic-hidpi.sh` | Any external display | auto-detect | max |

---

## Why HiDPI?

A **HiDPI** ("Retina") mode renders the UI at 2× the logical resolution,
then scales it down. Text and icons look dramatically sharper.

Example: a 4K monitor at `1920×1080 HiDPI` actually renders a **3840×2160**
framebuffer, then displays it at 1920×1080 logical size — that's 2× detail.

**Trade-off:** HiDPI uses more GPU/memory (a bigger framebuffer).
On an 8 GB Mac, if you're memory-constrained, native resolution frees some RAM.

---

## Refresh rate notes

| Rate | Best for |
|---|---|
| 60 Hz | Standard, lowest power draw |
| 120 Hz | MacBook Pro 14/16 (ProMotion) |
| 144–165 Hz | Gaming monitors, smoothest scrolling |
| 200 Hz+ | Competitive gaming |

Higher refresh = smoother motion but more power. On battery, macOS may
cap it automatically.

---

## HDR

HDR is **not** set by these profiles (it needs a windowserver plist change
or System Settings). To toggle it:

- **GUI:** System Settings → Displays → toggle *High Dynamic Range*
- **CLI:** `sudo bash scripts/03-display-setup.sh --hdr-on`

HDR needs a compatible display and cable (DisplayPort 1.4 / HDMI 2.0+).

---

## Adding your own profile

1. Find your display's screen ID:
   ```bash
   ./bin/displayplacer list
   ```
2. Copy an existing profile, replace the IDs and resolution.
3. Submit a PR! See [CONTRIBUTING.md](../CONTRIBUTING.md).

---

## Troubleshooting

| Problem | Fix |
|---|---|
| "Screen Recording permission" | System Settings → Privacy → Screen Recording → enable Terminal |
| Resolution reverts after unplug | Re-run the profile; or set up an auto-config agent |
| No 165 Hz option | Check cable (needs DP 1.4 / HDMI 2.0+) and monitor OSD setting |
| Blurry text | Make sure `scaling:on` is in the profile (HiDPI) |
| Black screen | Wait 15 s — macOS reverts automatically if a mode fails |
