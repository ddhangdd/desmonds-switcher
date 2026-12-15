# Desmond’s Switcher

A personal macOS window switcher forked from [AltTab v11.11.0](https://github.com/lwouis/alt-tab-macos/tree/v11.11.0) (GPL-3.0) for Apple Silicon. Fully local and offline, with independent preferences (`local.personal.AltTabLocal`) and no updater, telemetry, or licensing services.

## Filter by selected app

1. Hold **Option** + **Tab** to highlight any window (e.g. Microsoft Edge).
2. Keep holding **Option** and press **A** to show only that app’s windows.
3. Cycle with **Tab** or arrow keys, press **A** again to restore all apps, or release **Option** to switch.

**Before (`Option` + `Tab`)**

![All open windows with Microsoft Edge highlighted](docs/switcher-all-windows.png)

**After (`Option` + `A`)**

![Filtered to Microsoft Edge windows with the active filter header](docs/switcher-app-filter.png)

The filter resets automatically when the switcher closes, respects window exclusions, and temporarily expands one-window-per-app shortcuts.

### Customize the filter key

**A** is just the default — rebind it to any key or shortcut (or clear it) under **Settings → Controls → Shortcuts when active… → Filter by selected app**. The header hint updates automatically.

![Settings → Controls → Shortcuts when active highlighting Filter by selected app](docs/settings-filter-shortcut.png)

## Search windows

1. Hold **Option** + **Tab**, then tap **S** while holding **Option**.
2. Release **Option** and type part of any app name or window title.
3. Navigate with arrow keys, press **Return** to switch, or press **Escape** to exit search.

Search works together with the app filter — while typing, bare **A** inserts `a`, and **Option + A** toggles the app filter without leaving search.

![Live window search combined with the Microsoft Edge app filter](docs/switcher-search.png)

## Quick settings

| Goal | Location |
| --- | --- |
| Switch layout (Thumbnails / App Icons / Titles) | Appearance |
| Adaptive thumbnail sizing | Appearance → Size → **Auto** *(default)* |
| Always open in search mode | Appearance → After keys are released → **Search** |
| Change the app filter or search key | Controls → Shortcuts when active… |
| Add custom shortcuts (up to 9) | Controls → **+** |
| Cursor follows focus | Controls → Additional controls → **Never** *(default)* |

## Build & test

Requires Apple Silicon, Apple Command Line Tools (tested with Swift 6.4.2 / macOS 27 SDK), and Python 3 — no full Xcode needed.

```sh
python3 build.py --test          # Optimized build + 56 offscreen self-tests
python3 build.py --quick --test  # Faster unoptimized dev build
```

Output is written to `build/Desmond’s Switcher.app` (move any previous build out of `build/` first). If a `Desmond Local Code Signing` certificate is in your Keychain, `build.py` signs with it automatically so macOS Accessibility and Screen Recording permissions persist across rebuilds; otherwise it signs ad hoc (override via `--sign "<identity>"` or `DESMOND_SIGN_IDENTITY`).

To re-run tests against an installed build:

```sh
"/Applications/Desmond’s Switcher.app/Contents/MacOS/Desmond’s Switcher" --self-test
```

> **Note:** Quit the official AltTab before launching Desmond’s Switcher (it checks at startup and won't conflict with your original AltTab settings).

## License & credits

Distributed under [GNU GPL v3](LICENCE.md). Based on [AltTab](https://github.com/lwouis/alt-tab-macos) by Louis Pontoise and contributors — see [local changes](resources/Local-build.md), [contributors](resources/contributors.md), and [acknowledgments](resources/acknowledgments.md).
