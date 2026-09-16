# 🖥️ Display Guide

Everything about getting the sharpest, smoothest image on your Mac.

---

## The two settings that matter

### 1. HiDPI ("Retina" scaling)

macOS can render the UI at **2×** the logical resolution, then scale it down.
The result: crisp text and icons.

| Mode | Framebuffer | Looks like | RAM cost |
|---|---|---|---|
| Native 3840×2160 | 3840×2160 | Small, sharp | High |
| **1920×1080 HiDPI** | 3840×2160 | Normal, **very sharp** | High |
| 1920×1080 native | 1920×1080 | Normal, blurry | Low |
| 2560×1440 native | 2560×1440 | Medium, okay | Medium |

`scaling:on` in displayplacer = HiDPI.

### 2. Refresh rate

| Rate | Feel | Notes |
|---|---|---|
| 60 Hz | Standard | Lowest power |
| 120 Hz | Smooth | ProMotion MacBooks |
| 144 Hz | Very smooth | Gaming monitors |
| 165 Hz+ | Buttery | Needs DisplayPort 1.4 / HDMI 2.0+ |

Higher refresh = smoother scrolling and animation, but more power draw.

---

## Finding your best mode

```bash
./bin/displayplacer list
```

Look for lines like:

```
mode 147: res:1920x1080 hz:165 color_depth:8 scaling:on <-- current mode
```

- `scaling:on` → HiDPI (sharp)
- `hz:165` → refresh rate
- `color_depth:8` → 8-bit; `10` = 10-bit HDR-ready

---

## Applying a mode

```bash
./bin/displayplacer "id:<SCREEN-ID> res:1920x1080 hz:165 color_depth:8 enabled:true scaling:on origin:(0,0) degree:0"
```

Or use a ready-made profile:

```bash
bash display-profiles/apply.sh
```

---

## HDR

HDR needs:
- A compatible display (HDR10 / DisplayHDR 400+)
- The right cable (DisplayPort 1.4 or HDMI 2.0+)
- HDR enabled in macOS

**GUI:** System Settings → Displays → *High Dynamic Range* → ON

**CLI:**
```bash
sudo bash scripts/03-display-setup.sh --hdr-on
```

> The CLI method edits the windowserver displays plist. Back it up first:
> `sudo cp /Library/Preferences/com.apple.windowserver.displays.plist ~/Desktop/ws-backup.plist`

**Tip:** For desktop work, many people prefer HDR **off** — it can make the
desktop look washed out. Turn it on for HDR video/gaming only.

---

## Multiple displays

Order matters. `origin:(0,0)` = main display.

```
External (main):   origin:(0,0)
Internal (left):   origin:(-1920,-1200)
```

Negative X = to the left. Positive = to the right.

---

## Keeping settings after unplugging

macOS forgets display modes when a monitor disconnects. Options:

1. **Re-run the profile** when you plug back in
2. **Auto-config agent** (macOS only, advanced):
   create a LaunchAgent that re-applies every 60 s

---

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Blurry text | `scaling:off` | Use a `scaling:on` mode |
| No 165 Hz option | Cable/port limit | Use DP 1.4 or HDMI 2.0+; check monitor OSD |
| Black screen after change | Unsupported mode | Wait 15 s — macOS auto-reverts |
| "Screen Recording" prompt | displayplacer needs it | System Settings → Privacy → Screen Recording |
| Display resets on wake | macOS quirk | Re-run profile; or auto-config agent |
| HDR greyed out | Cable/display unsupported | Check cable spec; try DP instead of HDMI |
| Colors look off | Wrong profile | System Settings → Displays → Color Profile → sRGB |

---

## Command cheat-sheet

```bash
./bin/displayplacer list                     # show all modes
./bin/displayplacer "id:X res:..."           # apply a mode
bash display-profiles/apply.sh               # auto-apply best
bash display-profiles/apply.sh --hz 120      # force a refresh rate
bash display-profiles/apply.sh --list        # raw mode list
```
