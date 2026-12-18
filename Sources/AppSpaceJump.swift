import Cocoa

enum AppSpaceJump {
    static var isActive = false

    static func install() {
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { note in
            guard isActive,
                  let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  app.processIdentifier != getpid()
            else { return }
            jump(to: app)
        }
    }

    private static func jump(to app: NSRunningApplication) {
        guard let layout = SystemSpaces.currentLayout() else { return }
        let appSpaces = SystemSpaces.spaceIDs(forProcess: app.processIdentifier)
        let indices = layout.spaceIDs.indices.filter { appSpaces.contains(layout.spaceIDs[$0]) }
        guard !indices.contains(layout.activeIndex),
              let target = indices.min(by: { abs($0 - layout.activeIndex) < abs($1 - layout.activeIndex) })
        else { return }
        log("jumping to Space \(target + 1) for \(app.localizedName ?? "app")")
        SpaceNavigator.jump(toIndex: target)
    }
}
