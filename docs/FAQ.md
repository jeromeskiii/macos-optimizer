# ❓ FAQ

---

### Is this safe to run?

Yes. Every script is plain text you can read before running. The only thing
ever downloaded is `displayplacer`, from its official GitHub releases — and
only if you use the display profiles. The mouse optimization is 100% native
and installs nothing. Nothing phones home. And `undo-restore.sh` reverts everything.

---

### Will this void my warranty?

No. These are user-level preferences — the same things you could change by
clicking around System Settings. Nothing modifies firmware or hardware.

---

### Does it work on my Mac?

Works on **macOS 13 Ventura → macOS 27 "Golden Gate"**, on both Apple Silicon
(M1–M4) and Intel. Scripts skip anything unsupported on your version.

---

### Do I need to know Terminal?

No. Run one command, pick a number from the menu. Or generate a double-clickable
app:

```bash
bash install.sh --gui
```

---

### Can I get more RAM?

**No.** On Apple Silicon, RAM is soldered into the chip. It cannot be upgraded.
On older Intel Macs with removable SO-DIMMs, you *can* — check your model at
[everymac.com](https://everymac.com).

For 8 GB machines, see [MEMORY-GUIDE.md](MEMORY-GUIDE.md).

---

### Will this make my Mac faster?

It removes *overhead* — animations, background telemetry, throttling. On a
healthy Mac that means a snappier feel. It won't turn an M1 into an M4, but it
removes the friction macOS adds by default.

---

### Why does it need sudo for some steps?

Privacy and power settings live in `/Library/Preferences/` and are owned by
root. macOS won't let a normal user change them. Only steps **02** (privacy)
and the power tweaks need sudo — everything else runs as you.

---

### Will macOS updates undo this?

Sometimes. Major updates can reset preferences and reload telemetry daemons.
Just re-run:

```bash
bash install.sh
```

---

### Does disabling telemetry break anything?

No. You lose nothing functional. Apple just receives less diagnostic data.
You may want to keep `CriticalUpdateInstall` on for automatic security patches
— see [PRIVACY-GUIDE.md](PRIVACY-GUIDE.md).

---

### My mouse still doesn't feel like a trackpad!

Two things to check, in order:

**1. Have you logged out since running the script?**

Pointer acceleration is read at login. Either log out and back in, or open
**System Settings → Mouse** and nudge the Tracking speed slider, then move it back.

**2. Is pointer acceleration actually off?**

```bash
defaults read -g com.apple.mouse.scaling
```

It should print `-1`. If it prints a positive number, acceleration is still on —
re-run `bash scripts/04-mouse-optimize.sh`.

**If it still feels wrong:** inertial (momentum) scrolling on a wheel mouse is
the one thing native macOS can't do. If that's what you're missing, a
third-party tool like [LinearMouse](https://linearmouse.app) or
[Mos](https://mos.caldis.me) will add it. This toolkit deliberately doesn't
require them.

---

### My screen went black after a display change!

Wait ~15 seconds. macOS automatically reverts an unsupported mode.
If it doesn't, reboot holding nothing — display modes reset on restart.

---

### Will HiDPI slow my Mac down?

Slightly — it renders a larger framebuffer, using more GPU and memory.
On an 8 GB Mac that can matter. See the trade-off section in
[MEMORY-GUIDE.md](MEMORY-GUIDE.md).

---

### Can I pick only some optimizations?

Yes. Every script runs standalone:

```bash
bash scripts/01-system-optimize.sh   # just performance
bash scripts/04-mouse-optimize.sh    # just mouse
```

Or use the interactive menu: `bash install.sh`

---

### How do I uninstall?

```bash
bash scripts/undo-restore.sh
```

Then delete the cloned folder. Nothing else is left behind — the mouse
optimization uses only native settings, so there's no app to uninstall.

---

### Is there a GUI?

```bash
bash install.sh --gui
```

Creates a double-clickable app on your Desktop.

---

### Something broke. What do I do?

1. Run `bash scripts/undo-restore.sh`
2. Reboot
3. If it persists, [open an issue](https://github.com/Rupeshkaadyan/macos-optimizer/issues)
   with your macOS version and which script you ran

---

### Can I contribute a profile for my Mac?

Yes please! See [CONTRIBUTING.md](../CONTRIBUTING.md). Display profiles are the
easiest first contribution.
