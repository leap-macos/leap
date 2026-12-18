import Foundation

@_silgen_name("SLSMainConnectionID")
private func SLSMainConnectionID() -> UInt32

@_silgen_name("SLSSessionSetCurrentSessionWorkspacePreferences")
private func SLSSessionSetCurrentSessionWorkspacePreferences(_ connection: UInt32, _ preferences: CFDictionary) -> Int32

enum AppFollowRule {
    private static let sessionKey = "WorkspaceSwitchOnAppActivation"
    private static let preferenceKey = "AppleSpacesSwitchOnActivate" as CFString
    private static let changeNotification = Notification.Name("com.apple.AppleSpacesSwitchOnActivate")
    private static var overriding = false
    private static var observer: NSObjectProtocol?

    static func setOverridden(_ overridden: Bool) {
        guard overridden != overriding else { return }
        overriding = overridden
        if overridden {
            observeSystemSettings()
            apply(false)
        } else {
            restore()
        }
    }

    static func restore() {
        apply(savedValue)
    }

    private static var savedValue: Bool {
        CFPreferencesAppSynchronize(kCFPreferencesAnyApplication)
        return CFPreferencesCopyAppValue(preferenceKey, kCFPreferencesAnyApplication) as? Bool ?? true
    }

    private static func apply(_ follows: Bool) {
        _ = SLSSessionSetCurrentSessionWorkspacePreferences(SLSMainConnectionID(),
                                                            [sessionKey: follows] as CFDictionary)
    }

    private static func observeSystemSettings() {
        guard observer == nil else { return }
        observer = DistributedNotificationCenter.default().addObserver(
            forName: changeNotification, object: nil, queue: .main
        ) { _ in
            if overriding { apply(false) }
        }
    }
}
