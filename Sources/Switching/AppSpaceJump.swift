import Cocoa

enum AppSpaceJump {
    static var isActive = false

    static var systemSwitchesOnActivation: Bool {
        let key = "AppleSpacesSwitchOnActivate" as CFString
        CFPreferencesAppSynchronize(kCFPreferencesAnyApplication)
        return CFPreferencesCopyAppValue(key, kCFPreferencesAnyApplication) as? Bool ?? true
    }

    static func install() {
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { note in
            guard isActive,
                  !systemSwitchesOnActivation,
                  let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  app.processIdentifier != getpid()
            else { return }
            jump(to: app)
        }
    }

    private static func jump(to app: NSRunningApplication) {
        guard !SystemSpaces.hasVisibleWindow(forProcess: app.processIdentifier) else { return }
        let layouts = SystemSpaces.allLayouts()
        let activeSpaces = Set(layouts.map(\.activeSpaceID))
        let appSpaces = SystemSpaces.spaceIDs(forProcess: app.processIdentifier).subtracting(activeSpaces)
        guard !appSpaces.isEmpty,
              let (layout, target) = nearestSpace(of: appSpaces, in: layouts)
        else { return }
        log("jumping to Space \(target + 1) for \(app.localizedName ?? "app")")
        SpaceNavigator.jump(toIndex: target, on: layout)
    }

    private static func nearestSpace(of appSpaces: Set<UInt64>, in layouts: [SpaceLayout]) -> (SpaceLayout, Int)? {
        let pointerDisplay = SystemSpaces.pointerDisplayIdentifier()
        let ordered = layouts.sorted { first, _ in first.displayIdentifier == pointerDisplay }
        for layout in ordered {
            let indices = layout.spaceIDs.indices.filter { appSpaces.contains(layout.spaceIDs[$0]) }
            if let target = indices.min(by: { abs($0 - layout.activeIndex) < abs($1 - layout.activeIndex) }) {
                return (layout, target)
            }
        }
        return nil
    }
}
