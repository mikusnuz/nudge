# Nudge Local

Local-only, privacy-hardened variant of [Nudge](https://github.com/mikusnuz/nudge) for personal use on macOS.

## What changed

- Removed launch analytics and the Plumbug/OpenPanel tracking client.
- Removed external promo menu items (Ko-fi / “Support Nudge”).
- Renamed the app to **Nudge Local** with bundle id `se.local.NudgeLocal`.
- Added **Custom Size**: configure width/height and an optional global shortcut to resize and center the focused window.
- Added CLI build/run/verify scripts (no Xcode UI required).

## What was preserved

- Core window snapping, drag-to-edge, hotkey customization, ignored apps, restore behavior, and SkyLight fallback.
- Accessibility permission flow (System Settings opener).
- Menu bar UI and existing snap shortcuts.

## Build

Full Xcode is required for CLI build/test; Command Line Tools alone are not enough.

```bash
./scripts/build-local.sh
```

Output: `./dist/NudgeLocal.app`

## Run

```bash
./scripts/run-local.sh
```

Grant **Accessibility** manually in **System Settings → Privacy & Security → Accessibility** when prompted.

## Verify

```bash
./scripts/verify-local-clean.sh
```

## Custom Size

1. Open **Settings… → Custom Size**.
2. Set width and height (minimum 320×240; defaults 1280×800).
3. Optionally record a global shortcut (leave unassigned to skip hotkey registration).
4. Use the shortcut or menu item **Apply Custom Size** on the focused window.
5. **Restore** still returns the previous frame.

## Signing

CLI builds use ad-hoc signing (`CODE_SIGN_IDENTITY=-`) for local runs only. This fork is not intended for distribution, notarization, or Homebrew release.

## Updating from upstream

```bash
git fetch upstream
git merge upstream/master   # or rebase, as you prefer
```

After merging, re-check that analytics, external URLs, and promo menu items were not reintroduced:

```bash
./scripts/verify-local-clean.sh
```

Re-apply local-only renames in `project.yml` / `Info.plist` if upstream touched them.
