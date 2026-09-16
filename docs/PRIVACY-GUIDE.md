# 🔒 Privacy Guide — what gets disabled and why

This guide documents **every** privacy-related change the toolkit makes.
Nothing is hidden. Read it, verify it, and decide for yourself.

---

## Why bother?

By default, macOS sends Apple:

- Crash and diagnostic reports
- Usage analytics
- Siri/dictation samples
- Advertising identifiers

Some people are fine with this. Some aren't. If you'd rather keep it local,
this toolkit turns it off.

> **Note:** This does **not** make you anonymous. It just stops *routine*
> diagnostic reporting. It is not a substitute for a VPN or Tor.

---

## What each setting does

### 1. Diagnostic report submission

**Key:** `/Library/Preferences/com.apple.SubmitDiagInfo`

| Setting | Default | Ours |
|---|---|---|
| `AutoSubmit` | true | **false** |
| `ThirdPartyData` | true | **false** |

Stops crash logs and system diagnostics being uploaded to Apple.

---

### 2. Analytics

**Key:** `/Library/Preferences/com.apple.analytics`

| Setting | Effect |
|---|---|
| `DNDAnalyticsDataSubmitted` | Stops usage analytics upload |
| `DNDImpressionDataSubmitted` | Stops ad-impression reporting |
| `DNDAppRatingPromotion` | Stops app-rating prompts |

---

### 3. Crash reporter dialogs

**Key:** `com.apple.CrashReporter`

| Setting | Effect |
|---|---|
| `DialogType = none` | No "App quit unexpectedly" popups |

Crash logs are still written **locally** to
`~/Library/Logs/DiagnosticReports/` — they're just not shown or uploaded.

---

### 4. Telemetry daemons

Unloaded via `launchctl`:

- `com.apple.analyticsd`
- `com.apple.diagnosticd`

> ⚠️ macOS may reload these after a system update. Re-run the script.

---

### 5. Software update background activity

**Key:** `/Library/Preferences/com.apple.SoftwareUpdate`

| Setting | Default | Ours |
|---|---|---|
| `AutomaticCheckEnabled` | true | **false** |
| `AutomaticDownload` | true | **false** |
| `CriticalUpdateInstall` | true | **false** |

You still get **security updates** — you just check for them manually
(System Settings → General → Software Update).

> **Recommendation:** keep `CriticalUpdateInstall` ON if you want
> security patches applied automatically. Comment it out if so.

---

### 6. Siri, Handoff, AirDrop

| Feature | Key | Effect |
|---|---|---|
| Siri | `com.apple.assistant.support` | Disabled |
| Dictation | same | Disabled |
| Handoff | `com.apple.coreservices.useractivityd` | Advertising/receiving off |
| AirDrop scanning | `com.apple.NetworkBrowser` | Background scan off |

AirDrop still works when you open the AirDrop window — it just doesn't
scan constantly in the background.

---

## What this does NOT touch

- iCloud sync (photos, files, keychain)
- Find My Mac
- FileVault
- Gatekeeper / XProtect
- System Integrity Protection (SIP)
- Location Services (manage in System Settings)

---

## Verifying the changes

```bash
# Diagnostic submission
defaults read /Library/Preferences/com.apple.SubmitDiagInfo 2>/dev/null

# Crash dialog
defaults read com.apple.CrashReporter DialogType

# Update checks
defaults read com.apple.SoftwareUpdate AutomaticCheckEnabled
```

Or check the GUI: **System Settings → Privacy & Security → Analytics & Improvements**
— all toggles should be **off**.

---

## Reverting

```bash
bash scripts/undo-restore.sh
```

Then restore system-level keys (printed at the end of the script):

```bash
sudo defaults write /Library/Preferences/com.apple.SubmitDiagInfo AutoSubmit -bool true
sudo defaults write /Library/Preferences/com.apple.SoftwareUpdate AutomaticCheckEnabled -bool true
sudo launchctl load -w /System/Library/LaunchDaemons/com.apple.analyticsd.plist
```

---

## A balanced take

Turning off telemetry:

**Pros**
- Less network chatter and background CPU
- Less data shared with a third party
- Slightly better battery on laptops

**Cons**
- Apple gets less signal to fix bugs you hit
- You must check for updates yourself
- Some features (like improved Siri) work less well

There's no single right answer. This toolkit gives you the *choice* —
which is the point.
