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
        go(to: start + (right ? 1 : -1), on: layout)
    }

    static func jump(toIndex target: Int) {
        guard let layout = SystemSpaces.currentLayout() else { return }
        go(to: target, on: layout)
    }

    private static func go(to target: Int, on layout: SpaceLayout) {
        guard layout.spaceIDs.indices.contains(target) else { return }
        let steps = target - (pendingIndex(on: layout) ?? layout.activeIndex)
        guard steps != 0 else { return }
        for _ in 0..<abs(steps) {
            DockGesture.post(right: steps > 0)
        }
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
