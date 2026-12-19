import Cocoa

@_silgen_name("SLSMainConnectionID")
private func SLSMainConnectionID() -> UInt32

@_silgen_name("SLSGetActiveSpace")
private func SLSGetActiveSpace(_ connection: UInt32) -> UInt64

@_silgen_name("SLSCopyManagedDisplaySpaces")
private func SLSCopyManagedDisplaySpaces(_ connection: UInt32) -> Unmanaged<CFArray>

@_silgen_name("SLSCopySpacesForWindows")
private func SLSCopySpacesForWindows(_ connection: UInt32, _ selector: Int32, _ windowIDs: CFArray) -> Unmanaged<CFArray>

@_silgen_name("SLSSetSymbolicHotKeyEnabled")
private func SLSSetSymbolicHotKeyEnabled(_ hotKey: Int32, _ enabled: Bool) -> Int32

@_silgen_name("SLSIsSymbolicHotKeyEnabled")
private func SLSIsSymbolicHotKeyEnabled(_ hotKey: Int32) -> Bool

struct SpaceLayout {
    let spaceIDs: [UInt64]
    let activeIndex: Int
    let displayIdentifier: String?

    var position: String { "Space \(activeIndex + 1) of \(spaceIDs.count)" }
    var activeSpaceID: UInt64 { spaceIDs[activeIndex] }
}

enum SystemSpaces {
    private static let connection = SLSMainConnectionID()
    private static let allSpacesSelector: Int32 = 7

    static var activeSpaceID: UInt64 { SLSGetActiveSpace(connection) }

    static func currentLayout() -> SpaceLayout? {
        guard let displays = SLSCopyManagedDisplaySpaces(connection).takeRetainedValue() as? [[String: Any]] else {
            return nil
        }
        if displays.count > 1, let layout = layoutUnderPointer(in: displays) {
            return layout
        }
        let active = activeSpaceID
        return displays.lazy.compactMap { layout(of: $0, activeSpaceID: active) }.first
    }

    static func allLayouts() -> [SpaceLayout] {
        let displays = SLSCopyManagedDisplaySpaces(connection).takeRetainedValue() as? [[String: Any]] ?? []
        return displays.compactMap { display in
            guard let current = (display["Current Space"] as? [String: Any])?["id64"] as? NSNumber else { return nil }
            return layout(of: display, activeSpaceID: current.uint64Value)
        }
    }

    static func spaceIDs(forProcess pid: pid_t) -> Set<UInt64> {
        let windows = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] ?? []
        let windowIDs = windows
            .filter { $0[kCGWindowOwnerPID as String] as? pid_t == pid && $0[kCGWindowLayer as String] as? Int == 0 }
            .compactMap { $0[kCGWindowNumber as String] as? UInt32 }
        guard !windowIDs.isEmpty else { return [] }
        let spaces = SLSCopySpacesForWindows(connection, allSpacesSelector, windowIDs as CFArray)
            .takeRetainedValue() as? [NSNumber] ?? []
        return Set(spaces.map(\.uint64Value))
    }

    static func hasVisibleWindow(forProcess pid: pid_t) -> Bool {
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.contains {
            $0[kCGWindowOwnerPID as String] as? pid_t == pid && $0[kCGWindowLayer as String] as? Int == 0
        }
    }

    static func displayBounds(forIdentifier identifier: String) -> CGRect? {
        let screenNumberKey = NSDeviceDescriptionKey("NSScreenNumber")
        for screen in NSScreen.screens {
            guard let number = screen.deviceDescription[screenNumberKey] as? NSNumber,
                  let uuid = CGDisplayCreateUUIDFromDisplayID(number.uint32Value)?.takeRetainedValue(),
                  CFUUIDCreateString(nil, uuid) as String == identifier
            else { continue }
            return CGDisplayBounds(number.uint32Value)
        }
        return nil
    }

    static func spaceHasWindows(_ spaceID: UInt64) -> Bool {
        let windows = CGWindowListCopyWindowInfo([.excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        let windowIDs = windows
            .filter { $0[kCGWindowLayer as String] as? Int == 0 }
            .compactMap { $0[kCGWindowNumber as String] as? UInt32 }
        guard !windowIDs.isEmpty else { return false }
        let spaces = SLSCopySpacesForWindows(connection, allSpacesSelector, windowIDs as CFArray)
            .takeRetainedValue() as? [NSNumber] ?? []
        return spaces.contains { $0.uint64Value == spaceID }
    }

    private static func layoutUnderPointer(in displays: [[String: Any]]) -> SpaceLayout? {
        guard let identifier = pointerDisplayIdentifier(),
              let display = displays.first(where: { $0["Display Identifier"] as? String == identifier }),
              let current = (display["Current Space"] as? [String: Any])?["id64"] as? NSNumber
        else { return nil }
        return layout(of: display, activeSpaceID: current.uint64Value)
    }

    private static func layout(of display: [String: Any], activeSpaceID: UInt64) -> SpaceLayout? {
        guard let spaces = display["Spaces"] as? [[String: Any]] else { return nil }
        let ids = spaces.compactMap { ($0["id64"] as? NSNumber)?.uint64Value }
        guard let index = ids.firstIndex(of: activeSpaceID) else { return nil }
        return SpaceLayout(spaceIDs: ids, activeIndex: index,
                           displayIdentifier: display["Display Identifier"] as? String)
    }

    static func pointerDisplayIdentifier() -> String? {
        let pointer = NSEvent.mouseLocation
        let screenNumberKey = NSDeviceDescriptionKey("NSScreenNumber")
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(pointer, $0.frame, false) }),
              let number = screen.deviceDescription[screenNumberKey] as? NSNumber,
              let uuid = CGDisplayCreateUUIDFromDisplayID(number.uint32Value)?.takeRetainedValue()
        else { return nil }
        return CFUUIDCreateString(nil, uuid) as String
    }
}

enum SystemShortcuts {
    static let spaceArrows: Set<Int32> = [79, 81]
    static let desktopNumbers: Set<Int32> = Set(118...126)

    private static var savedStates: [Int32: Bool] = [:]

    static func suppress(_ hotKeys: Set<Int32>) {
        for (hotKey, enabled) in savedStates where !hotKeys.contains(hotKey) {
            _ = SLSSetSymbolicHotKeyEnabled(hotKey, enabled)
            savedStates[hotKey] = nil
        }
        for hotKey in hotKeys where savedStates[hotKey] == nil {
            savedStates[hotKey] = SLSIsSymbolicHotKeyEnabled(hotKey)
            _ = SLSSetSymbolicHotKeyEnabled(hotKey, false)
        }
    }

    static func restoreFromPreferences() {
        let saved = UserDefaults(suiteName: "com.apple.symbolichotkeys")?
            .dictionary(forKey: "AppleSymbolicHotKeys") ?? [:]
        for hotKey in spaceArrows.union(desktopNumbers) {
            let entry = saved[String(hotKey)] as? [String: Any]
            let enabled = entry?["enabled"] as? Bool ?? spaceArrows.contains(hotKey)
            _ = SLSSetSymbolicHotKeyEnabled(hotKey, enabled)
        }
    }
}
