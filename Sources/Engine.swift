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
        DockGesture.velocityScale = Preferences.velocityScale
        HotKeys.apply(running && Preferences.shortcutEnabled ? Preferences.shortcutModifiers : nil)
        SwipeInterceptor.setActive(running && Preferences.swipeEnabled)
    }

    static func stop() {
        HotKeys.apply(nil)
        SwipeInterceptor.setActive(false)
    }
}

enum HotKeys {
    private(set) static var registrationFailed = false
    private static var active: ShortcutModifiers?
    private static var references: [EventHotKeyRef] = []
    private static var handlerInstalled = false
    private static var systemArrowsDisabled = false
    private static let signature: OSType = 0x424C_4E4B
    private static let leftID: UInt32 = 1
    private static let rightID: UInt32 = 2

    static func apply(_ modifiers: ShortcutModifiers?) {
        guard modifiers != active else { return }
        installHandlerIfNeeded()
        unregisterAll()
        setSystemArrowsDisabled(modifiers?.replacesSystemShortcut == true)
        active = modifiers
        if let modifiers { register(modifiers) }
    }

    private static func register(_ modifiers: ShortcutModifiers) {
        for (id, key) in [(leftID, kVK_LeftArrow), (rightID, kVK_RightArrow)] {
            var reference: EventHotKeyRef?
            let status = RegisterEventHotKey(UInt32(key), modifiers.carbonFlags,
                                             EventHotKeyID(signature: signature, id: id),
                                             GetApplicationEventTarget(), 0, &reference)
            guard status == noErr, let reference else {
                registrationFailed = true
                log("could not register \(modifiers.symbols) arrow shortcut (status \(status))")
                continue
            }
            references.append(reference)
        }
    }

    private static func unregisterAll() {
        references.forEach { UnregisterEventHotKey($0) }
        references.removeAll()
        registrationFailed = false
    }

    private static func setSystemArrowsDisabled(_ disabled: Bool) {
        guard disabled != systemArrowsDisabled else { return }
        SystemShortcuts.setSpaceArrowsEnabled(!disabled)
        systemArrowsDisabled = disabled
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
            SpaceNavigator.move(right: hotKey.id == HotKeys.rightID)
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
