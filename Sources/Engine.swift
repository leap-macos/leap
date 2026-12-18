import Cocoa
import Carbon.HIToolbox
import OSLog

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "blink", category: "blink")

func log(_ message: String) {
    FileHandle.standardError.write(Data("blink: \(message)\n".utf8))
    logger.notice("\(message, privacy: .public)")
}

enum Engine {
    static func update() {
        let running = AXIsProcessTrusted() && Preferences.enabled
        let spaces = running && Preferences.spacesEnabled
        DockGesture.velocityScale = Preferences.velocityScale
        HotKeys.apply(HotKeys.Configuration(
            modifiers: Preferences.shortcutModifiers,
            arrows: spaces && Preferences.shortcutEnabled,
            numbers: spaces && Preferences.desktopNumbersEnabled))
        SwipeInterceptor.setActive(spaces && Preferences.swipeEnabled)
        AppSpaceJump.isActive = running && Preferences.appsEnabled
    }

    static func stop() {
        HotKeys.apply(.off)
        SwipeInterceptor.setActive(false)
        AppSpaceJump.isActive = false
    }
}

enum HotKeys {
    struct Configuration: Equatable {
        var modifiers: ShortcutModifiers
        var arrows: Bool
        var numbers: Bool

        static let off = Configuration(modifiers: .control, arrows: false, numbers: false)
    }

    private(set) static var registrationFailed = false
    private static var active = Configuration.off
    private static var references: [EventHotKeyRef] = []
    private static var handlerInstalled = false
    private static let signature: OSType = 0x424C_4E4B
    private static let leftID: UInt32 = 1
    private static let rightID: UInt32 = 2
    private static let firstDesktopID: UInt32 = 101
    private static let numberKeys = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5,
                                     kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]

    static func apply(_ configuration: Configuration) {
        guard configuration != active else { return }
        installHandlerIfNeeded()
        unregisterAll()
        active = configuration
        SystemShortcuts.suppress(systemShortcutsReplaced(by: configuration))
        if configuration.arrows {
            register(kVK_LeftArrow, id: leftID, modifiers: configuration.modifiers)
            register(kVK_RightArrow, id: rightID, modifiers: configuration.modifiers)
        }
        if configuration.numbers {
            for (offset, key) in numberKeys.enumerated() {
                register(key, id: firstDesktopID + UInt32(offset), modifiers: configuration.modifiers)
            }
        }
    }

    private static func systemShortcutsReplaced(by configuration: Configuration) -> Set<Int32> {
        guard configuration.modifiers.replacesSystemShortcut else { return [] }
        var hotKeys: Set<Int32> = []
        if configuration.arrows { hotKeys.formUnion(SystemShortcuts.spaceArrows) }
        if configuration.numbers { hotKeys.formUnion(SystemShortcuts.desktopNumbers) }
        return hotKeys
    }

    private static func register(_ key: Int, id: UInt32, modifiers: ShortcutModifiers) {
        var reference: EventHotKeyRef?
        let status = RegisterEventHotKey(UInt32(key), modifiers.carbonFlags,
                                         EventHotKeyID(signature: signature, id: id),
                                         GetApplicationEventTarget(), 0, &reference)
        guard status == noErr, let reference else {
            registrationFailed = true
            log("could not register a \(modifiers.symbols) shortcut (key \(key), status \(status))")
            return
        }
        references.append(reference)
    }

    private static func handle(_ id: UInt32) {
        switch id {
        case leftID: SpaceNavigator.move(right: false)
        case rightID: SpaceNavigator.move(right: true)
        default: SpaceNavigator.jump(toIndex: Int(id - firstDesktopID))
        }
    }

    private static func unregisterAll() {
        references.forEach { UnregisterEventHotKey($0) }
        references.removeAll()
        registrationFailed = false
    }

    private static func installHandlerIfNeeded() {
        guard !handlerInstalled else { return }
        handlerInstalled = true
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var hotKey = EventHotKeyID()
            let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                           EventParamType(typeEventHotKeyID), nil,
                                           MemoryLayout<EventHotKeyID>.size, nil, &hotKey)
            guard status == noErr, hotKey.signature == HotKeys.signature else { return status }
            HotKeys.handle(hotKey.id)
            return noErr
        }, 1, &pressed, nil, nil)
    }
}

enum SwipeInterceptor {
    private static var tap: CFMachPort?
    private static var isActive = false
    private static var isTracking = false
    private static var hasSwitched = false

    static func setActive(_ active: Bool) {
        guard active != isActive else { return }
        if active, tap == nil { createTap() }
        guard let tap else { return }
        isActive = active
        resetGesture()
        CGEvent.tapEnable(tap: tap, enable: active)
    }

    private static func createTap() {
        let mask = (CGEventMask(1) << DockGesture.gestureEventType)
            | (CGEventMask(1) << DockGesture.dockControlEventType)
        guard let newTap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                             options: .defaultTap, eventsOfInterest: mask,
                                             callback: { _, type, event, _ in SwipeInterceptor.handle(type, event) },
                                             userInfo: nil)
        else {
            log("could not create the trackpad event tap")
            return
        }
        tap = newTap
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, newTap, 0), .commonModes)
        Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in reviveIfNeeded() }
    }

    private static func reviveIfNeeded() {
        guard isActive, let tap, AXIsProcessTrusted(), !CGEvent.tapIsEnabled(tap: tap) else { return }
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    private static func resetGesture() {
        isTracking = false
        hasSwitched = false
    }

    private static func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        let passThrough = Unmanaged.passUnretained(event)
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            resetGesture()
            reviveIfNeeded()
            return passThrough
        }
        if event.getIntegerValueField(.eventSourceUserData) == DockGesture.eventTag {
            return passThrough
        }
        guard DockGesture.isHorizontalSwipe(event) else {
            let isGesture = event.getIntegerValueField(DockGesture.typeField) == DockGesture.gestureEventType
            return isGesture && isTracking ? nil : passThrough
        }
        return handleSwipe(event, passThrough: passThrough)
    }

    private static func handleSwipe(_ event: CGEvent, passThrough: Unmanaged<CGEvent>) -> Unmanaged<CGEvent>? {
        switch DockGesture.Phase(rawValue: event.getIntegerValueField(DockGesture.phaseField)) {
        case .began:
            isTracking = true
            hasSwitched = false
            return nil
        case .changed:
            switchOnce(toward: event.getDoubleValueField(DockGesture.progressField))
            return isTracking ? nil : passThrough
        case .ended:
            let wasTracking = isTracking
            switchOnce(toward: event.getDoubleValueField(DockGesture.velocityXField))
            resetGesture()
            guard wasTracking else { return passThrough }
            guard DockGesture.requiresHIDPayload else { return nil }
            event.setDoubleValueField(DockGesture.progressField, value: 0)
            event.setDoubleValueField(DockGesture.velocityXField, value: 0)
            event.setDoubleValueField(DockGesture.velocityYField, value: 0)
            return passThrough
        case .cancelled:
            resetGesture()
            return nil
        case nil:
            return isTracking ? nil : passThrough
        }
    }

    private static func switchOnce(toward direction: Double) {
        guard isTracking, !hasSwitched, direction != 0 else { return }
        hasSwitched = true
        SpaceNavigator.move(right: direction > 0)
    }
}
