import Foundation
import Carbon.HIToolbox

enum ShortcutModifiers: String, CaseIterable, Identifiable {
    case control
    case controlOption
    case controlCommand
    case optionCommand
    case controlShift

    var id: String { rawValue }

    var symbols: String {
        switch self {
        case .control: return "⌃"
        case .controlOption: return "⌃⌥"
        case .controlCommand: return "⌃⌘"
        case .optionCommand: return "⌥⌘"
        case .controlShift: return "⌃⇧"
        }
    }

    var carbonFlags: UInt32 {
        switch self {
        case .control: return UInt32(controlKey)
        case .controlOption: return UInt32(controlKey | optionKey)
        case .controlCommand: return UInt32(controlKey | cmdKey)
        case .optionCommand: return UInt32(optionKey | cmdKey)
        case .controlShift: return UInt32(controlKey | shiftKey)
        }
    }

    var replacesSystemShortcut: Bool { self == .control }
}

enum Preferences {
    enum Key {
        static let enabled = "enabled"
        static let spacesEnabled = "spacesEnabled"
        static let appsEnabled = "appsEnabled"
        static let desktopNumbersEnabled = "desktopNumbersEnabled"
        static let shortcutEnabled = "shortcutEnabled"
        static let swipeEnabled = "swipeEnabled"
        static let showMenuBarIcon = "showMenuBarIcon"
        static let showSpaceNumber = "showSpaceNumber"
        static let shortcutModifiers = "shortcutModifiers"
        static let switchSpeed = "switchSpeed"
    }

    static let defaults = UserDefaults.standard

    static func registerDefaults() {
        defaults.register(defaults: [
            Key.enabled: true,
            Key.spacesEnabled: true,
            Key.appsEnabled: true,
            Key.desktopNumbersEnabled: false,
            Key.shortcutEnabled: true,
            Key.swipeEnabled: true,
            Key.showMenuBarIcon: true,
            Key.showSpaceNumber: true,
            Key.shortcutModifiers: ShortcutModifiers.control.rawValue,
            Key.switchSpeed: 0.0,
        ])
    }

    static var enabled: Bool {
        get { defaults.bool(forKey: Key.enabled) }
        set { defaults.set(newValue, forKey: Key.enabled) }
    }

    static var spacesEnabled: Bool { defaults.bool(forKey: Key.spacesEnabled) }
    static var appsEnabled: Bool { defaults.bool(forKey: Key.appsEnabled) }
    static var desktopNumbersEnabled: Bool { defaults.bool(forKey: Key.desktopNumbersEnabled) }
    static var shortcutEnabled: Bool { defaults.bool(forKey: Key.shortcutEnabled) }
    static var swipeEnabled: Bool { defaults.bool(forKey: Key.swipeEnabled) }
    static var showMenuBarIcon: Bool { defaults.bool(forKey: Key.showMenuBarIcon) }
    static var showSpaceNumber: Bool { defaults.bool(forKey: Key.showSpaceNumber) }

    static var shortcutModifiers: ShortcutModifiers {
        ShortcutModifiers(rawValue: defaults.string(forKey: Key.shortcutModifiers) ?? "") ?? .control
    }

    static var switchSpeed: Double { defaults.double(forKey: Key.switchSpeed) }

    static var velocityScale: Double { pow(0.02, min(max(switchSpeed, 0), 1)) }
}
