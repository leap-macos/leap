import Cocoa

enum SpaceNavigator {
    private struct PendingMove {
        let index: Int
        let displayIdentifier: String?
        let date: Date
    }

    private static var pending: PendingMove?
    private static let cursorRestoreDelay: TimeInterval = 0.15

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

    static func jump(toIndex target: Int, on layout: SpaceLayout) {
        guard let display = layout.displayIdentifier,
              display != SystemSpaces.pointerDisplayIdentifier(),
              let bounds = SystemSpaces.displayBounds(forIdentifier: display),
              let pointer = CGEvent(source: nil)?.location
        else {
            go(to: target, on: layout)
            return
        }
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        CGWarpMouseCursorPosition(center)
        go(to: target, on: layout)
        DispatchQueue.main.asyncAfter(deadline: .now() + cursorRestoreDelay) {
            guard CGEvent(source: nil)?.location == center else { return }
            CGWarpMouseCursorPosition(pointer)
        }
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

    private static func appHasVisibleWindows() -> Bool {
        NSApp.windows.contains { $0.isVisible && $0.styleMask.contains(.titled) }
    }
}
