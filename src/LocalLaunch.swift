import Cocoa

enum LocalLaunch {
    static let officialIdentifier = "com.lwouis.alt-tab-macos"

    static func canStart() -> Bool {
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: officialIdentifier).isEmpty else { return true }
        let alert = NSAlert()
        alert.messageText = "AltTab is already running"
        alert.informativeText = "Both apps use Option–Tab. Quit AltTab from its menu bar icon, then open \(App.name) again. Your original settings will stay in place."
        alert.addButton(withTitle: "Close \(App.name)")
        App.shared.activate(ignoringOtherApps: true)
        alert.runModal()
        return false
    }
}
