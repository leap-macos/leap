import Cocoa

enum SpaceNavigator {
    private struct PendingMove {
        let index: Int
        let displayIdentifier: String?
        let date: Date
    }

    private static var pending: PendingMove?

    private static var settleTime: TimeInterval {
        DockGesture.requiresHIDPayload ? 0.4 : 0.25
    }

    static func move(right: Bool) {
        guard let layout = SystemSpaces.currentLayout() else {
            DockGesture.post(right: right)
            return
        }
        let start = pendingIndex(on: layout) ?? layout.activeIndex
        let target = start + (right ? 1 : -1)
        guard layout.spaceIDs.indices.contains(target) else { return }
        DockGesture.post(right: right)
        pending = PendingMove(index: target, displayIdentifier: layout.displayIdentifier, date: Date())
    }

    private static func pendingIndex(on layout: SpaceLayout) -> Int? {
        guard let pending,
              pending.displayIdentifier == layout.displayIdentifier,
              Date().timeIntervalSince(pending.date) < settleTime
        else { return nil }
        return pending.index
    }
}

enum EmptySpaceGuard {
    static func install() {
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
        ) { _ in
            guard !appHasVisibleWindows(),
                  !SystemSpaces.spaceHasWindows(SystemSpaces.activeSpaceID)
            else { return }
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    static func appHasVisibleWindows() -> Bool {
        NSApp.windows.contains { $0.isVisible && $0.styleMask.contains(.titled) }
    }
}
