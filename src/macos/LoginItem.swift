import Cocoa

/// Owns the `startAtLogin` preference's side effect: writing / removing the app's launchd plist
/// under `~/Library/LaunchAgents`. Extracted from `PreferencesEvents` so launchd-plist plumbing
/// stays separate from menu bar and trackpad settings.
///
/// docs: https://developer.apple.com/library/archive/technotes/tn2083/_index.html#//apple_ref/doc/uid/DTS10003794-CH1-SECTION23
/// docs: man launchd.plist
enum LoginItem {
    private static func launchAgentPlist(executablePath: String) -> NSDictionary {
        [
            "Label": App.bundleIdentifier,
            "Program": executablePath,
            "RunAtLoad": true,
            "LimitLoadToSessionType": "Aqua",
            // starting from macOS 13, AssociatedBundleIdentifiers is required, otherwise the UI in
            // System Settings > General > Login Items, will show "Louis Pontoise" instead of "AltTab.app"
            "AssociatedBundleIdentifiers": App.bundleIdentifier,
            // "ProcessType: If left unspecified, the system will apply light resource limits to the job,
            //               throttling its CPU usage and I/O bandwidth"
            "ProcessType": "Interactive",
            // "LegacyTimers": If this key is set to true, timers created by the job will opt into less
            //                 efficient but more precise behavior and not be coalesced with other timers.
            "LegacyTimers": true,
        ]
    }

    static func isInstalledApplicationsPath(_ path: String, homeDirectory: String = NSHomeDirectory()) -> Bool {
        let standardized = URL(fileURLWithPath: path).standardizedFileURL.path
        let userApps = URL(fileURLWithPath: homeDirectory).appendingPathComponent("Applications").standardizedFileURL.path
        return standardized.hasPrefix("/Applications/") || standardized.hasPrefix(userApps + "/")
    }

    static func shouldModifyExistingLaunchAgent(currentExecutable: String, existingProgram: String?,
                                                existingProgramExists: Bool, userInitiated: Bool,
                                                homeDirectory: String = NSHomeDirectory()) -> Bool {
        if userInitiated { return true }
        guard let existingProgram, existingProgram != currentExecutable else { return true }
        if !existingProgramExists { return true }
        return isInstalledApplicationsPath(currentExecutable, homeDirectory: homeDirectory)
    }

    /// Each installation owns only its own launchd property list.
    /// Automatic startup sync preserves an existing valid login item when running a development build
    /// outside `/Applications` or `~/Applications`.
    static func applyCurrentPreference(userInitiated: Bool = false) {
        do {
            try writePlistToDisk(Preferences.startAtLogin, userInitiated: userInitiated)
        } catch {
            Logger.error { "Failed to write plist file to disk. error:\(error)" }
        }
    }

    private static func writePlistToDisk(_ enabled: Bool, userInitiated: Bool) throws {
        var launchAgentsPath = (try? FileManager.default.url(for: .libraryDirectory, in: .userDomainMask, appropriateFor: nil, create: false)) ?? URL(fileURLWithPath: "~/Library", isDirectory: true)
        launchAgentsPath.appendPathComponent("LaunchAgents", isDirectory: true)
        if !FileManager.default.fileExists(atPath: launchAgentsPath.path) {
            try FileManager.default.createDirectory(at: launchAgentsPath, withIntermediateDirectories: false)
            Logger.debug { launchAgentsPath.absoluteString + " created" }
        }
        launchAgentsPath.appendPathComponent("\(App.bundleIdentifier).plist", isDirectory: false)
        let executablePath = Bundle.main.executablePath ?? "/Applications/\(App.name).app/Contents/MacOS/\(App.name)"
        let existingProgram = existingProgramPath(at: launchAgentsPath)
        let existingProgramExists = existingProgram.map { FileManager.default.fileExists(atPath: $0) } ?? false
        guard shouldModifyExistingLaunchAgent(currentExecutable: executablePath, existingProgram: existingProgram,
                                              existingProgramExists: existingProgramExists, userInitiated: userInitiated) else {
            Logger.info { "Preserving existing login item at \(existingProgram ?? "") while running from \(executablePath)" }
            return
        }
        if enabled {
            let data = try PropertyListSerialization.data(fromPropertyList: launchAgentPlist(executablePath: executablePath), format: .xml, options: 0)
            try data.write(to: launchAgentsPath, options: [.atomic])
            Logger.debug { launchAgentsPath.absoluteString + " written" }
        } else if FileManager.default.fileExists(atPath: launchAgentsPath.path) {
            try FileManager.default.removeItem(at: launchAgentsPath)
            Logger.debug { launchAgentsPath.absoluteString + " removed" }
        }
    }

    private static func existingProgramPath(at plistUrl: URL) -> String? {
        guard let data = try? Data(contentsOf: plistUrl),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return nil }
        return plist["Program"] as? String
    }
}
