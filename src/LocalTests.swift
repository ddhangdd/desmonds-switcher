import Cocoa
import ShortcutRecorder

/// Exercises the same settings, search, sizing and shortcut code that ships in the app.
/// The test branch exits before starting the event loop or requesting system permissions.
enum LocalTests {
    static let running = CommandLine.arguments.contains("--self-test")
    static private(set) var overrides: [String: Any] = [:]

    private static func check(_ condition: @autoclosure () -> Bool, _ label: String) {
        guard condition() else {
            fputs("FAIL  \(label)\n", stderr)
            exit(1)
        }
        print("PASS  \(label)")
        fflush(stdout)
    }

    static func run() {
        check(App.bundleIdentifier == "local.personal.AltTabLocal", "Independent bundle identifier")
        check(App.name == "Desmond’s Switcher" && Bundle.main.executableURL?.lastPathComponent == App.name, "Desmond’s Switcher name and executable")
        _ = App.shared
        Preferences.registerDefaults()
        let prefs = UserDefaults.standard
        prefs.setVolatileDomain(Preferences.defaultValues, forName: UserDefaults.argumentDomain)
        check(Preferences.nextWindowShortcut[0]?.carbonKeyCode == 48 && Preferences.searchShortcut != nil && Preferences.searchShortcut?.keyCode == Preferences.shortcutFromKeyEquivalent("S")?.keyCode, "Tab and S triggers")
        for key in ["nextWindowShortcut", "nextWindowShortcut2", "shortcutCount"] { CachedUserDefaults.removeFromCache(key) }
        var values = Preferences.defaultValues
        values["shortcutCount"] = "9"
        values["showAppsOrWindows3"] = GroupAppsPreference.mainWindow.indexAsString
        values["appsToShow3"] = AppsToShowPreference.all.indexAsString
        for index in 0..<9 {
            let id = Preferences.indexToName("nextWindowShortcut", index)
            values[id] = Preferences.defaultShortcut(String(index + 1))
            overrides[Preferences.indexToName("appearanceStyleOverride", index)] = String(index % 3)
        }
        overrides["shortcutStyleOverride9"] = ShortcutStylePreference.searchOnRelease.indexAsString
        overrides["appearanceSizeOverride9"] = AppearanceSizePreference.small.indexAsString
        values.merge(overrides) { _, value in value }
        prefs.setVolatileDomain(values, forName: UserDefaults.argumentDomain)
        check(!Preferences.startAtLogin && Preferences.cursorFollowFocus == .never, "Startup off and cursor stays put")
        check(Preferences.appearanceSize == .auto, "Automatic sizing by default")
        check(Preferences.shortcutCount == 9 && Preferences.maxShortcutCount == 9, "Nine shortcut slots")
        check((0..<9).allSatisfy { Preferences.effectiveAppearanceStyle($0).index == $0 % 3 }, "Thumbnails, app icons and title layouts per shortcut")
        check(Preferences.effectiveAppearanceSize(0) == .auto && Preferences.effectiveAppearanceSize(8) == .small, "Independent sizing overrides")
        check(Preferences.effectiveShortcutStyle(0) == .focusOnRelease && Preferences.effectiveShortcutStyle(8) == .searchOnRelease, "Search on release is independent")
        check(SearchModeResolver.enableEditing(mode: .off) == .enterEditing, "Search shortcut enters editing")
        check(SearchTestable.tierMatch(query: "saf", text: "Safari") != nil && SearchTestable.tierMatch(query: "budget", text: "April Budget.xlsx") != nil && SearchTestable.tierMatch(query: "xyz", text: "Maps") == nil, "Search by app and window title with negative control")
        let sizes: [AppearanceSizePreference] = [.large, .medium, .small]
        let fits: [AppearanceSizePreference?] = [620,420,280,60].map { height in
            TileGridLayout.firstSizeThatFits(sizes, heightMax: CGFloat(height)) { size in
                size == .large ? 590 : size == .medium ? 380 : 250
            }
        }
        check(fits == [.large,.medium,.small,.small], "Automatic size selection and fallback")
        check(App.appIcon.width > 0 && NSImage(named: "menubar-0") != nil, "Bundled icons")
        ControlsTab.initializePreferencesDependentState()
        let triggers = (0..<9).compactMap { ControlsTab.shortcuts[Preferences.indexToName("nextWindowShortcut", $0)]?.shortcut.carbonKeyCode }
        check(Set(triggers).count == 9 && ControlsTab.shortcuts["searchShortcut"] != nil, "Nine distinct shortcut bindings and a search binding, without registering system hotkeys")
        let permissionPanel = PermissionsWindow()
        check(!permissionPanel.isVisible && permissionPanel.contentView!.fittingSize.width > 0, "Permissions panel renders offscreen")
        Appearance.update()
        TilesPanel.updateMaxPossibleThumbnailSize()
        TilesPanel.updateMaxPossibleAppIconSize()
        let panel = TilesPanel()
        check(!panel.isVisible && panel.contentView != nil, "Switcher panel initializes offscreen")
        let settings = SettingsWindow()
        settings.contentView?.layoutSubtreeIfNeeded()
        check(settings.contentView != nil && !settings.isVisible, "Settings window and shortcut recorder load offscreen")
        ControlsTab.selectShortcutAndShowAppearance(8)
        settings.contentView?.layoutSubtreeIfNeeded()
        check(ControlsTab.shortcutControls["nextWindowShortcut9"] != nil && Preferences.effectiveAppearanceStyle(8) == .titles, "Ninth shortcut appearance editor")
        let active = ShortcutsWhenActiveSheet()
        active.contentView?.layoutSubtreeIfNeeded()
        check(!active.isVisible && ControlsTab.shortcutControls["filterAppShortcut"] != nil &&
              ControlsTab.conflictLabel("filterAppShortcut") == "Filter by selected app", "Filter shortcut editor and conflict label")
        let aboutView = AboutTab.makeContentView()
        let aboutWindow = AboutWindow()
        check(aboutView.fittingSize.width > 0 && !aboutWindow.isVisible, "About tab default view and About window load offscreen")
        check(Preferences.defaultValues["updatePolicy"] == nil && Preferences.defaultValues["crashPolicy"] == nil, "Unused updater and crash policies are absent")
        testLoginItemGuard()
        testAppFilterHeaderFormatting()
        testPreShowFilterChord()
        testAppFilter()
    }

    private static func testLoginItemGuard() {
        let home = "/Users/tester"
        let installed = "/Applications/Desmond’s Switcher.app/Contents/MacOS/Desmond’s Switcher"
        let userInstalled = "\(home)/Applications/Desmond’s Switcher.app/Contents/MacOS/Desmond’s Switcher"
        let devBuild = "\(home)/work/DesmondSwitcher/build/Desmond’s Switcher.app/Contents/MacOS/Desmond’s Switcher"
        check(!LoginItem.shouldModifyExistingLaunchAgent(currentExecutable: devBuild, existingProgram: installed,
                                                         existingProgramExists: true, userInitiated: false, homeDirectory: home),
              "Dev launch preserves existing valid login item")
        check(LoginItem.shouldModifyExistingLaunchAgent(currentExecutable: installed, existingProgram: "/Applications/Desmond.app/Contents/MacOS/Desmond",
                                                        existingProgramExists: true, userInitiated: false, homeDirectory: home)
              && LoginItem.shouldModifyExistingLaunchAgent(currentExecutable: userInstalled, existingProgram: installed,
                                                           existingProgramExists: true, userInitiated: false, homeDirectory: home),
              "Installed app updates login item path")
        check(LoginItem.shouldModifyExistingLaunchAgent(currentExecutable: devBuild, existingProgram: installed,
                                                        existingProgramExists: false, userInitiated: false, homeDirectory: home),
              "Missing login item target is replaced")
        check(LoginItem.shouldModifyExistingLaunchAgent(currentExecutable: devBuild, existingProgram: installed,
                                                        existingProgramExists: true, userInitiated: true, homeDirectory: home),
              "Explicit user toggle updates login item")
    }

    private static func testAppFilterHeaderFormatting() {
        let holdOption = Shortcut(code: .none, modifierFlags: [.option], characters: nil, charactersIgnoringModifiers: nil)
        let bareA = Shortcut(code: .ansiA, modifierFlags: [], characters: "a", charactersIgnoringModifiers: "a")
        let optionA = Shortcut(code: .ansiA, modifierFlags: [.option], characters: "å", charactersIgnoringModifiers: "a")
        let shiftA = Shortcut(code: .ansiA, modifierFlags: [.shift], characters: "A", charactersIgnoringModifiers: "a")
        let commandA = Shortcut(code: .ansiA, modifierFlags: [.command], characters: "a", charactersIgnoringModifiers: "a")
        let space = Shortcut(code: .space, modifierFlags: [], characters: " ", charactersIgnoringModifiers: " ")
        let escape = Shortcut(code: .escape, modifierFlags: [], characters: "\u{1b}", charactersIgnoringModifiers: "\u{1b}")
        let returnKey = Shortcut(code: .return, modifierFlags: [], characters: "\r", charactersIgnoringModifiers: "\r")
        check(AppFilterHeader.shortcutLabel(for: bareA, hold: holdOption, isSearchEditing: false) == "A"
              && AppFilterHeader.shortcutLabel(for: bareA, hold: holdOption, isSearchEditing: true) == "⌥A",
              "Filter header adds hold modifier in search mode for bare letter")
        check(AppFilterHeader.shortcutLabel(for: optionA, hold: holdOption, isSearchEditing: false) == "⌥A"
              && AppFilterHeader.shortcutLabel(for: optionA, hold: holdOption, isSearchEditing: true) == "⌥A",
              "Filter header deduplicates hold modifier")
        check(AppFilterHeader.shortcutLabel(for: shiftA, hold: holdOption, isSearchEditing: true) == "⌥⇧A",
              "Filter header unions shift and hold modifiers in canonical order")
        check(AppFilterHeader.shortcutLabel(for: commandA, hold: holdOption, isSearchEditing: true) == "⌘A",
              "Filter header does not prepend hold modifier to Command shortcuts")
        check(AppFilterHeader.shortcutLabel(for: space, hold: holdOption, isSearchEditing: false) == "Space"
              && AppFilterHeader.shortcutLabel(for: space, hold: holdOption, isSearchEditing: true) == "⌥Space"
              && AppFilterHeader.shortcutLabel(for: escape, hold: holdOption, isSearchEditing: true) == "⎋"
              && AppFilterHeader.shortcutLabel(for: returnKey, hold: holdOption, isSearchEditing: true) == "↩"
              && AppFilterHeader.shortcutLabel(for: nil, hold: holdOption, isSearchEditing: false) == "",
              "Filter header formats non-letter keys and empty bindings cleanly")
    }

    private static func testPreShowFilterChord() {
        let codeA = Preferences.shortcutFromKeyEquivalent("A")!.carbonKeyCode
        let codeS = Preferences.shortcutFromKeyEquivalent("S")!.carbonKeyCode
        KeyboardEvents.armPreShowFilterChord(for: 0)
        check(KeyboardEvents.matchesPreShowFilterChord(keyCode: codeA, modifiers: [.option])
              && KeyboardEvents.matchesPreShowFilterChord(keyCode: codeA, modifiers: [.option, .capsLock])
              && !KeyboardEvents.matchesPreShowFilterChord(keyCode: codeA, modifiers: [])
              && !KeyboardEvents.matchesPreShowFilterChord(keyCode: codeS, modifiers: [.option]),
              "Pre-show filter chord matches Option-A with or without Caps Lock and ignores bare A")
        KeyboardEvents.clearPreShowFilterChord()
        check(!KeyboardEvents.matchesPreShowFilterChord(keyCode: codeA, modifiers: [.option]),
              "Clearing pre-show filter chord stops interception")
        let customShortcuts: [String: ATShortcut] = [
            "holdShortcut": ATShortcut(Shortcut(code: .none, modifierFlags: [.option], characters: nil, charactersIgnoringModifiers: nil), "holdShortcut", .global, .up, 0),
            "filterAppShortcut": ATShortcut(Shortcut(code: .ansiA, modifierFlags: [.command], characters: "a", charactersIgnoringModifiers: "a"), "filterAppShortcut", .local, .down, nil),
        ]
        let cmdChord = KeyboardEvents.preShowFilterChord(for: 0, shortcuts: customShortcuts)
        check(cmdChord != nil
              && cmdChord!.matches(keyCode: codeA, modifiers: cocoaToCarbonFlags([.command]))
              && cmdChord!.matches(keyCode: codeA, modifiers: cocoaToCarbonFlags([.command, .option]))
              && !cmdChord!.matches(keyCode: codeA, modifiers: cocoaToCarbonFlags([.option])),
              "Pre-show Command-modified filter chord accepts bare Command or Command+Hold")
    }

    /// Use our own process handle for the sample apps, with no foreign accessibility observers.
    /// The windows only exist in this process. Render the actual grid without ordering the panel in.
    private static func testAppFilter() {
        func sample(_ pid: pid_t, _ id: String, _ name: String) -> Application {
            let app = Application(.current, pid: getpid())
            app.state = ApplicationState(pid: pid, bundleIdentifier: id, localizedName: name, isHidden: false)
            app.icon = App.appIcon
            return app
        }
        func window(_ id: UInt32, _ app: Application, _ title: String) -> Window {
            let window = Window(app)
            window.tracked = TrackedWindow(id: "wid-\(id)", wid: id, pid: app.pid, title: title,
                                           size: CGSize(width: 920, height: 600), position: .zero,
                                           spaceIds: [1], spaceIndexes: [1])
            window.trackingSource = .native
            window.lastFocusOrder = Int(id)
            return window
        }
        let edge = sample(1001, "com.microsoft.edgemac", "Microsoft Edge")
        let notes = sample(1002, "com.apple.Notes", "Notes")
        let notesWindow = window(1, notes, "Microsoft Edge — Budget notes")
        let first = window(2, edge, "News")
        let second = window(4, edge, "Budget")
        let all = [notesWindow, first, window(3, notes, "Tasks"), second]
        Windows.list = all
        defer { SwitcherSession.current = nil; Windows.list = [] }
        TilesView.growPoolToCoverWindows()
        let binding = ControlsTab.shortcuts["filterAppShortcut"]!
        let code = Preferences.shortcutFromKeyEquivalent("A")!.carbonKeyCode
        check(binding.scope == .local && binding.shortcut.carbonKeyCode == code && !binding.shouldTrigger(), "A is local to the switcher")
        let session = SwitcherSession()
        session.windowIdsAtSummon = Set(all.map { $0.id })
        session.forceDoNothingOnRelease = true
        SwitcherSession.current = session
        func press(_ repeating: Bool = false) {
            _ = handleKeyboardEvent(nil, nil, code, [.option], repeating)
        }
        func visible() -> [String] { Windows.list.filter(Windows.shouldDisplay).map { $0.id } }
        press()
        check(session.appFilter == nil, "No implicit app filter before any selection")
        session.select(index: 1, id: first.id, from: .catalogue)
        session.hoveredTarget = notesWindow.id
        session.hoveredIndex = 0
        press()
        check(visible() == [first.id, second.id] && Windows.selectedWindow() === first && session.hoveredTarget == nil,
              "Option-A keeps the highlighted Edge window and excludes lookalike titles")
        session.forceDoNothingOnRelease = false
        binding.executeAction(false, nil)
        binding.executeAction(false, nil)
        check(!session.forceDoNothingOnRelease && Windows.selectedWindow() === first &&
              ControlsTab.shortcuts["holdShortcut"]?.shouldTrigger() == true, "Releasing Option still commits the filtered selection")
        session.forceDoNothingOnRelease = true
        press(true)
        check(session.appFilter != nil, "Holding the filter key cannot toggle it repeatedly")
        ATShortcut.lastEventIsARepeat = false
        for index in 0...2 {
            session.shortcutIndex = index
            Appearance.update()
            TilesPanel.shared.updateContents(nil)
            let labels = TilesView.appFilterHeader.subviews.compactMap { ($0 as? NSTextField)?.stringValue }
            check(!TilesPanel.shared.isVisible && TilesView.rows.flatMap { $0 }.compactMap { $0.window_?.id } == [first.id, second.id] &&
                  labels.contains("Microsoft Edge  ·  2 windows") && labels.contains("A  Show all apps") &&
                  TilesView.appFilterHeader.frame.minY >= TilesView.scrollView.frame.maxY,
                  "Filtered tiles, header and hint in layout \(index + 1)")
        }
        session.shortcutIndex = 0
        Windows.cycleSelectedWindowIndex(1)
        check(Windows.selectedWindow() === second, "Tab skips other apps")
        Windows.cycleSelectedWindowIndex(1)
        check(Windows.selectedWindow() === first, "Tab wraps inside the filtered list")
        Windows.cycleSelectedWindowIndex(-1)
        check(Windows.selectedWindow() === second, "Reverse cycling wraps inside the filtered list")
        press()
        TilesPanel.shared.updateContents(nil)
        check(visible() == all.map { $0.id } && Windows.selectedWindow() === second && TilesView.appFilterHeader.superview == nil,
              "A restores all apps, preserves the latest selection and removes the header")
        first.shouldShowTheUser = false
        press()
        check(visible() == [second.id], "Existing exclusions remain in force")
        first.shouldShowTheUser = true
        TilesView.startSearchSession(true)
        func searchKey(_ flags: NSEvent.ModifierFlags) -> SearchKeyResult {
            let event = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0,
                windowNumber: 0, context: nil, characters: "a", charactersIgnoringModifiers: "a",
                isARepeat: false, keyCode: UInt16(code))!
            return TilesView.handleSearchEditingKeyDown(event)
        }
        check(searchKey([]) == .passToField && searchKey([.option]) == .passToShortcuts, "A types in search and Option-A filters")
        Windows.updateSearchQuery("Budget")
        Windows.updateSelectedWindow()
        TilesPanel.shared.updateContents(nil)
        let searchLabels = TilesView.appFilterHeader.subviews.compactMap { ($0 as? NSTextField)?.stringValue }
        check(visible() == [second.id] && TilesView.appFilterHeader.frame.minY >= TilesView.searchField.frame.maxY
              && searchLabels.contains("Microsoft Edge  ·  1 window") && searchLabels.contains("⌥A  Show all apps"),
              "Search only within Edge, with separate search and filter controls")
        Windows.updateSearchQuery("zzzzzz")
        Windows.updateSelectedWindow()
        press()
        check(session.appFilter == nil && visible().isEmpty, "A can clear the filter with zero results")
        TilesView.startSearchSession(false)
        Windows.updateSelectedWindow()
        Windows.list = all
        check(session.representativeByPid.isEmpty, "Filtering in the all-windows view leaves grouped shortcuts unchanged")
        session.shortcutIndex = 2
        Windows.refreshWhichWindowsToShowTheUser()
        session.select(index: 1, id: first.id, from: .catalogue)
        check(visible().count == 2 && Windows.selectedWindow() === first, "One representative per app before filtering")
        press()
        check(visible() == [first.id, second.id], "Filtering expands grouped windows for the selected app")
        Windows.cycleSelectedWindowIndex(1)
        press()
        check(visible().count == 2 && Windows.selectedWindow() === second, "Restoring grouping keeps the chosen window")
        session.shortcutIndex = 0
        all.forEach { $0.shouldShowTheUser = true }
        press()
        Windows.list = [notesWindow]
        Windows.updateSelectedWindow()
        check(visible().isEmpty && Windows.selectedWindow() == nil, "Losing the filtered app cannot redirect release to another app")
        SwitcherSession.current = SwitcherSession()
        check(visible() == [notesWindow.id] && SwitcherSession.current?.appFilter == nil, "A new switcher starts unfiltered")
        let unbundled = ApplicationState(pid: 7, bundleIdentifier: nil, localizedName: "Editor", isHidden: false)
        var unrelated = unbundled
        unrelated.pid += 1
        var anotherInstance = edge.state
        anotherInstance.pid += 2
        check(unbundled.matchesApp(unbundled) && !unbundled.matchesApp(unrelated) && edge.state.matchesApp(anotherInstance),
              "App identity covers separate instances and handles missing bundle identifiers")
    }
}
