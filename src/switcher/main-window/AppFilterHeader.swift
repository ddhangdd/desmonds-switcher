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
        let app = filter.localizedName ?? filter.bundleIdentifier ?? NSLocalizedString("Selected app", comment: "")
        let windows = count == 1
            ? NSLocalizedString("1 window", comment: "")
            : String(format: NSLocalizedString("%d windows", comment: ""), count)
        name.stringValue = "\(app)  ·  \(windows)"
        name.setAccessibilityLabel(String(format: NSLocalizedString("Filtered to %@, %@", comment: ""), app, windows))
        name.textColor = Appearance.fontColor
        let hold = ControlsTab.shortcuts[Preferences.indexToName("holdShortcut", session.shortcutIndex)]?.shortcut
        let key = Self.shortcutLabel(for: Preferences.filterAppShortcut, hold: hold, isSearchEditing: TilesView.isSearchEditing)
        hint.stringValue = key.isEmpty ? "" : "\(key)  \(NSLocalizedString("Show all apps", comment: ""))"
        symbol.frame = NSRect(x: 4, y: 1, width: 18, height: 18)
        let end = bounds.width - 4
        let hintWidth = min(ceil(hint.intrinsicContentSize.width), bounds.width * 0.45)
        hint.frame = NSRect(x: end - hintWidth, y: 2, width: hintWidth, height: 16)
        name.frame = NSRect(x: 26, y: 1, width: max(0, hint.frame.minX - 34), height: 18)
    }

    /// Formats the shortcut hint shown on the trailing edge of the filter header.
    /// Unions the hold modifiers in search-editing mode only when `SearchModeResolver.editingShortcutMatch`
    /// requires them (printable or modifier-only shortcuts without Command/Control), avoiding duplicate glyphs.
    static func shortcutLabel(for shortcut: Shortcut?, hold: Shortcut?, isSearchEditing: Bool) -> String {
        guard let shortcut, shortcut.keyCode != .none || !shortcut.modifierFlags.isEmpty else { return "" }
        let relevantModifiers: NSEvent.ModifierFlags = [.command, .option, .control, .shift]
        var effectiveModifiers = shortcut.modifierFlags.intersection(relevantModifiers)
        let holdModifiers = (hold?.modifierFlags ?? []).intersection(relevantModifiers)
        if isSearchEditing, !holdModifiers.isEmpty {
            let hasCommandModifier = effectiveModifiers.contains(.command) || effectiveModifiers.contains(.control)
            let isPrintable = shortcut.keyCode == .none || isPrintableKeyCode(shortcut.keyCode)
            if isPrintable && !hasCommandModifier {
                effectiveModifiers.formUnion(holdModifiers)
            }
        }
        let modifierGlyphs = effectiveModifiers.isEmpty
            ? ""
            : (SymbolicModifierFlagsTransformer.shared.transformedValue(NSNumber(value: effectiveModifiers.rawValue)) ?? "")
        let keyGlyph: String
        if shortcut.keyCode == .none {
            keyGlyph = ""
        } else {
            keyGlyph = LiteralKeyCodeTransformer.shared.transformedValue(NSNumber(value: shortcut.keyCode.rawValue))
                ?? shortcut.keyEquivalent.uppercased()
        }
        return modifierGlyphs + keyGlyph
    }

    private static func isPrintableKeyCode(_ keyCode: KeyCode) -> Bool {
        guard let symbol = SymbolicKeyCodeTransformer.shared.transformedValue(NSNumber(value: keyCode.rawValue)),
              let scalar = symbol.unicodeScalars.first else { return false }
        let value = scalar.value
        if value < 0x20 || value == 0x7F { return false }
        if value >= 0xF700 && value <= 0xF8FF { return false }
        return true
    }
}
