# Contributing to macOS Optimizer

Thanks for wanting to help! This project exists so anyone can make their Mac
fast, private, and beautiful — with no guesswork.

---

## Ways to contribute

| Type | Examples |
|---|---|
| 🖥️ **Display profile** | Add a preset for your Mac model or monitor |
| ⚡ **New optimization** | A setting that measurably helps |
| 🐛 **Bug fix** | A script that fails on some macOS version |
| 📖 **Docs** | Clarify a guide, fix a typo |
| 🌍 **Translation** | Translate the README |

---

## Adding a display profile

1. Get your display's screen ID:
   ```bash
   ./bin/displayplacer list
   ```
   If `bin/displayplacer` doesn't exist yet, run `bash display-profiles/apply.sh` once.

2. Copy an existing profile as a template:
   ```bash
   cp display-profiles/generic-hidpi.sh display-profiles/<your-model>.sh
   ```

3. Update the comment header and the `res:` / `hz:` / `color_depth:` values
   to match your display's best mode.

4. Test it:
   ```bash
   bash display-profiles/<your-model>.sh
   ```
   If your screen goes black, wait ~15 seconds — macOS auto-reverts.

5. Add a row to the table in `display-profiles/README.md`.

---

## Adding a new optimization

**Rules:**

1. **No sudo unless absolutely required.** If you need it, say so clearly in the header.
2. **Must be reversible.** Add the matching `defaults delete` to `scripts/undo-restore.sh`.
3. **Must be idempotent.** Running twice must be safe.
4. **Must degrade gracefully.** Skip silently if a key isn't supported on the user's macOS.
5. **Comment every change** with what it does and why.

**Template:**

```bash
#!/bin/bash
# ============================================================
#  NN — Short title
#  What it does. Whether sudo is needed. How to undo.
# ============================================================

set -uo pipefail

# --- What this does ---
defaults write com.example.thing Key -bool true 2>/dev/null
echo "  ✓ Something optimized"
```

---

## Script style guide

- Start with `set -uo pipefail`
- Use `2>/dev/null` on `defaults` calls (keys vary by macOS version)
- Colours: define once, disable when not a TTY
- Print `✓` for success, `!` for warnings, `✗` for errors
- Keep each script runnable on its own

---

## Testing before you PR

```bash
# Syntax check every script
for f in scripts/*.sh display-profiles/*.sh install.sh; do
    bash -n "$f" && echo "OK  $f" || echo "FAIL $f"
done

# Optional: shellcheck
brew install shellcheck
shellcheck scripts/*.sh
```

Then verify undo works:

```bash
bash scripts/undo-restore.sh
```

---

## Commit messages

Use a short prefix:

```
feat:  add MacBook Pro 16" M4 display profile
fix:   handle missing displayplacer on first run
docs:  clarify HDR toggle requirements
```

---

## Pull request checklist

- [ ] Scripts pass `bash -n`
- [ ] `undo-restore.sh` reverts my change
- [ ] Tested on my macOS version (note it in the PR)
- [ ] README/docs updated if needed
- [ ] No secrets, tokens, or personal paths committed

---

## Code of conduct

Be kind. Assume good intent. Help newcomers — everyone was new once.

---

## Questions?

Open an issue. There are no stupid questions here.
