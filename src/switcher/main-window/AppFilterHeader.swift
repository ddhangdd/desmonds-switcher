import Cocoa
import ShortcutRecorder

/// A compact header that exists only while the selected-app filter is active.
final class AppFilterHeader: NSView {
    static let reservedHeight: CGFloat = 30
    private let symbol = NSImageView()
    private let name = NSTextField(labelWithString: "")
    private let hint = NSTextField(labelWithString: "")

    override init(frame: NSRect) {
        super.init(frame: frame)
        symbol.image = NSImage(systemSymbolName: "line.3.horizontal.decrease.circle.fill", accessibilityDescription: nil)
        symbol.symbolConfiguration = .init(pointSize: 15, weight: .medium)
        symbol.contentTintColor = .controlAccentColor
        name.font = .systemFont(ofSize: 13, weight: .semibold)
        name.lineBreakMode = .byTruncatingTail
        hint.font = .systemFont(ofSize: 12, weight: .medium)
        hint.textColor = .secondaryLabelColor
        hint.alignment = .right
        [symbol, name, hint].forEach { addSubview($0) }
    }

    required init?(coder: NSCoder) { fatalError("Use init(frame:)") }

    func update(_ filter: ApplicationState, count: Int, session: SwitcherSession) {
        let app = filter.localizedName ?? filter.bundleIdentifier ?? "Selected app"
        let windows = count == 1 ? "1 window" : "\(count) windows"
        name.stringValue = "\(app)  ·  \(windows)"
        name.setAccessibilityLabel("Filtered to \(app), \(windows)")
        name.textColor = Appearance.fontColor
        var key = Preferences.filterAppShortcut?.keyEquivalent.uppercased() ?? ""
        if TilesView.isSearchEditing, !key.isEmpty {
            let hold = ControlsTab.shortcuts[Preferences.indexToName("holdShortcut", session.shortcutIndex)]?.shortcut
            key = (hold?.keyEquivalent ?? "") + key
        }
        hint.stringValue = key.isEmpty ? "" : "\(key)  Show all apps"
        symbol.frame = NSRect(x: 4, y: 1, width: 18, height: 18)
        let end = bounds.width - 4
        let hintWidth = min(ceil(hint.intrinsicContentSize.width), bounds.width * 0.45)
        hint.frame = NSRect(x: end - hintWidth, y: 2, width: hintWidth, height: 16)
        name.frame = NSRect(x: 26, y: 1, width: max(0, hint.frame.minX - 34), height: 18)
    }
}
