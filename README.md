# Desmond’s Switcher

This is a personal build of [AltTab 11.11.0](https://github.com/lwouis/alt-tab-macos/tree/v11.11.0). The local app is signed ad hoc for Apple silicon. It has separate preferences, starts with launch at login off, and receives no automatic updates. It does not activate an official Pro license.

## Filter by the highlighted app

1. Hold **Option** and tap **Tab** to highlight a window, such as Microsoft Edge.
2. Keep holding Option and tap **A**. The picker shows the eligible windows of the highlighted app with a count at the top. It uses macOS window ownership and needs no browser extension or access to individual browser tabs.
3. Tap **Tab** or use the arrow keys to move within those windows. Release Option to switch with the default controls. Tap **A** again to restore the previous list, or press **Escape** to cancel.

**Before (`Option` + `Tab`)** — all open windows with Microsoft Edge highlighted:

![Desmond’s Switcher showing all open windows with Microsoft Edge highlighted](docs/switcher-all-windows.png)

**After (`Option` + `A`)** — filtered to Microsoft Edge windows with the active filter header and `A  Show all apps` hint:

![Desmond’s Switcher filtered to Microsoft Edge windows after pressing Option+A](docs/switcher-app-filter.png)

The filter clears each time the switcher closes or changes shortcuts. It respects your window exclusions and can expand a shortcut that normally shows one window per app.

### Customize the filter shortcut

The filter key defaults to **A**, but you can rebind it to **any key or shortcut you prefer** (or clear it completely) under **Settings → Controls → Shortcuts when active… → Filter by selected app**. The switcher header hint updates automatically to reflect your chosen key:

![Settings → Controls → Shortcuts when active with the Filter by selected app shortcut highlighted](docs/settings-filter-shortcut.png)

## Search windows

You can filter open windows by typing any part of an **application name** or **window title**, with live match highlighting and relevance ranking:

1. Hold **Option** and tap **Tab** to open the switcher.
2. While still holding **Option**, tap **S** to open the search bar.
3. **Release Option** and start typing — matching text is highlighted directly in each window title.
4. Use the **arrow keys** to move between matches, press **Return** to switch, or press **Escape** to exit search.

Search also composes seamlessly with **Filter by selected app**: narrow to a single app first (or press **Option + A** while searching — bare **A** types the letter `a`, while holding the shortcut modifier toggles the app filter):

![Desmond’s Switcher combining live title search with the Microsoft Edge app filter](docs/switcher-search.png)

To open directly in search mode every time without pressing **S**, set **Appearance → After keys are released → Search** (globally or per shortcut under **Controls**).

The local build keeps the identifier `local.personal.AltTabLocal` so it can use your existing AltTab Local preferences. Quit the old copy before using Desmond’s Switcher. The login item follows the new app path when the existing start-at-login preference is enabled. macOS may require fresh approval for the rebuilt executable.

## First launch

1. Quit the regular AltTab using its menu bar icon. Leave it installed.
2. Open **Desmond’s Switcher.app** from Finder. If you want to keep it somewhere else, move it there before granting permissions.
3. Follow the app's permission prompts. Accessibility lets it focus windows. Screen Recording lets it display window pictures and previews. You can skip Screen Recording to use icons or titles without previews. macOS lists the local build separately.
4. Press **Option–Tab** to bring up the switcher. Hold Option and press **S** to start searching. Release Option and type part of a title or app name. Press Return to switch.

The local copy checks whether the official app is already open and exits after showing a message if so. To switch back, quit Desmond’s Switcher and open the original AltTab. Avoid enabling both copies at login.

## Settings

| What you want | Where to find it |
| --- | --- |
| Switch between thumbnails, app icons and a compact list | Appearance → Thumbnails, App Icons or Titles |
| Fit thumbnails to the number of windows | Appearance → Size → Auto |
| Open in search mode every time | Appearance → After keys are released → Search |
| Change or clear the app filter key | Controls → Shortcuts when active → Filter by selected app |
| Change the search key | Controls → Shortcuts when active → Search |
| Make a shortcut with its own filters and appearance | Controls → +, then set the trigger and choose Filtering or Appearance |
| Keep the pointer in place | Controls → Additional controls → Cursor follows focus → Never |

Auto and Never are the initial settings. The first two shortcuts cover all apps and the current app. Up to nine keyboard shortcuts can be configured. Your regular AltTab settings are independent.

## Build from this folder

On an Apple silicon Mac with Apple's Command Line Tools and Python 3, run the following in Terminal from the extracted source directory. The build was tested with Swift 6.4.2 and the macOS 27 SDK. A recent SDK is needed for the macOS 26 AppKit declarations.

```sh
python3 build.py --test
```

The script compiles the vendored ShortcutRecorder code and the app, packages the resources, applies a local signature and verifies it. The result is `build/Desmond’s Switcher.app`. Move a previous build out of that folder before rebuilding. A different signature may require granting macOS permissions again. No developer account, download or activation is part of this build.

For a fast unoptimized build, add `--quick`. If a valid `Desmond Local Code Signing` certificate is present in your Keychain, `build.py` uses it automatically so macOS privacy permissions survive rebuilds; otherwise it falls back to ad hoc signing (override with `--sign "<identity>"`, `--sign -`, or `DESMOND_SIGN_IDENTITY`). To repeat the checks against a finished app, run the following from the source directory.

```sh
"build/Desmond’s Switcher.app/Contents/MacOS/Desmond’s Switcher" --self-test
```

The tests use process-local sample settings. They instantiate the switcher, permissions and settings panels offscreen and check app filtering, navigation, grouping, search, shortcut bindings and sizing using sample windows. They do not register global shortcuts, focus real windows or capture the screen. The full upstream Xcode test suite was unavailable on the build machine.

See [local changes and credits](resources/Local-build.md) and [GNU GPL v3](LICENCE.md).
