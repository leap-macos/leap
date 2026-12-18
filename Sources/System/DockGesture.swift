import Cocoa

enum DockGesture {
    enum Phase: Int64 {
        case began = 1
        case changed = 2
        case ended = 4
        case cancelled = 8
    }

    static let eventTag: Int64 = 0x424C_4E4B
    static let gestureEventType: Int64 = 29
    static let dockControlEventType: Int64 = 30
    static var velocityScale = 1.0

    static let typeField = field(55)
    static let hidTypeField = field(110)
    static let motionField = field(123)
    static let progressField = field(124)
    static let positionXField = field(125)
    static let velocityXField = field(129)
    static let velocityYField = field(130)
    static let phaseField = field(132)

    private static let dockSwipeHIDType: Int64 = 23
    private static let horizontalMotion: Int64 = 1
    private static let legacyVelocity = 2000.0
    private static let payloadVelocity = 9999.0
    private static let restingProgress = 1e-4
    private static let finalPayloadProgress = 0.1
    private static let swipePositionX = 0.1

    static var requiresHIDPayload: Bool {
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27
    }

    static func isHorizontalSwipe(_ event: CGEvent) -> Bool {
        event.getIntegerValueField(typeField) == dockControlEventType
            && event.getIntegerValueField(hidTypeField) == dockSwipeHIDType
            && event.getIntegerValueField(motionField) == horizontalMotion
    }

    static func post(right: Bool) {
        let usesPayload = requiresHIDPayload
        let events = usesPayload ? payloadEvents(right: right) : legacyEvents(right: right)
        guard events.count == 3 else { return }
        for event in events {
            event.post(tap: .cgSessionEventTap)
            if usesPayload { postCompanion() }
        }
    }

    private static let phases: [Phase] = [.began, .changed, .ended]

    private static func field(_ number: UInt32) -> CGEventField {
        unsafeBitCast(number, to: CGEventField.self)
    }

    private static func legacyEvents(right: Bool) -> [CGEvent] {
        let sign: Double = right ? 1 : -1
        let velocity = legacyVelocity * velocityScale * sign
        return phases.compactMap { phase in
            guard let event = makeSwipe(phase: phase, progress: restingProgress * sign) else { return nil }
            event.setDoubleValueField(velocityXField, value: velocity)
            event.setDoubleValueField(velocityYField, value: velocity)
            event.setIntegerValueField(.eventSourceUserData, value: eventTag)
            return event
        }
    }

    private static func payloadEvents(right: Bool) -> [CGEvent] {
        let sign = (right ? -1.0 : 1.0) * naturalScrollingSign()
        return phases.compactMap { phase in
            let isFinal = phase == .ended
            let progress = (isFinal ? finalPayloadProgress : restingProgress) * sign
            let velocity = isFinal ? payloadVelocity * velocityScale * sign : 0
            guard let base = makeSwipe(phase: phase, progress: progress) else { return nil }
            base.setDoubleValueField(positionXField, value: swipePositionX)
            base.setDoubleValueField(velocityXField, value: velocity)
            let payload = HIDSwipePayload(phase: phase, progress: progress, positionX: swipePositionX,
                                          velocityX: velocity, timestamp: base.timestamp)
            guard let event = payload.attach(to: base) else { return nil }
            event.setIntegerValueField(.eventSourceUserData, value: eventTag)
            return event
        }
    }

    private static func makeSwipe(phase: Phase, progress: Double) -> CGEvent? {
        guard let event = CGEvent(source: nil) else { return nil }
        event.setIntegerValueField(typeField, value: dockControlEventType)
        event.setIntegerValueField(hidTypeField, value: dockSwipeHIDType)
        event.setIntegerValueField(motionField, value: horizontalMotion)
        event.setIntegerValueField(phaseField, value: phase.rawValue)
        event.setDoubleValueField(progressField, value: progress)
        return event
    }

    private static func postCompanion() {
        guard let companion = CGEvent(source: nil) else { return }
        companion.setIntegerValueField(typeField, value: gestureEventType)
        companion.setIntegerValueField(.eventSourceUserData, value: eventTag)
        companion.post(tap: .cgSessionEventTap)
    }

    private static func naturalScrollingSign() -> Double {
        let key = "com.apple.swipescrolldirection" as CFString
        let natural = CFPreferencesCopyAppValue(key, kCFPreferencesAnyApplication) as? Bool ?? true
        return natural ? 1 : -1
    }
}

struct HIDSwipePayload {
    let phase: DockGesture.Phase
    let progress: Double
    let positionX: Double
    let velocityX: Double
    let timestamp: UInt64

    private static let rawPayloadField: UInt16 = 0x106D
    private static let serializedVersion: [UInt8] = [0, 0, 0, 2]

    func attach(to event: CGEvent) -> CGEvent? {
        guard let serialized = event.data as Data?,
              serialized.prefix(4).elementsEqual(Self.serializedVersion) else { return nil }
        let body = encoded()
        var data = serialized
        data.appendBigEndian(UInt16(body.count))
        data.appendBigEndian(Self.rawPayloadField)
        data.append(body)
        return CGEvent(withDataAllocator: nil, data: data as CFData)
    }

    private func encoded() -> Data {
        let carriesVelocity = velocityX != 0 || phase == .ended
        var data = Data()
        data.appendLittleEndian(timestamp != 0 ? timestamp : mach_absolute_time())
        data.appendLittleEndian(UInt64(0))
        data.appendLittleEndian(UInt32(0))
        data.appendLittleEndian(UInt32(0))
        data.appendLittleEndian(UInt32(carriesVelocity ? 2 : 1))

        data.appendLittleEndian(UInt32(40))
        data.appendLittleEndian(UInt32(23))
        data.appendLittleEndian(UInt32(phase.rawValue & 0xFF) << 24)
        data.appendLittleEndian(UInt32(0))
        data.appendLittleEndian(Self.fixedPoint(positionX))
        data.appendLittleEndian(Int32(0))
        data.appendLittleEndian(Int32(0))
        data.appendLittleEndian(UInt32(0))
        data.appendLittleEndian(UInt16(1))
        data.appendLittleEndian(UInt16(3))
        data.appendLittleEndian(Self.fixedPoint(progress))

        guard carriesVelocity else { return data }
        data.appendLittleEndian(UInt32(28))
        data.appendLittleEndian(UInt32(9))
        data.appendLittleEndian(UInt32(0))
        data.appendLittleEndian(UInt32(1))
        data.appendLittleEndian(Self.fixedPoint(velocityX))
        data.appendLittleEndian(Int32(0))
        data.appendLittleEndian(Int32(0))
        return data
    }

    private static func fixedPoint(_ value: Double) -> Int32 {
        let scaled = Int32(clamping: Int64((value * 65536).rounded(.towardZero)))
        guard scaled == 0, value != 0 else { return scaled }
        return value > 0 ? 1 : -1
    }
}

private extension Data {
    mutating func appendLittleEndian<T: FixedWidthInteger>(_ value: T) {
        Swift.withUnsafeBytes(of: value.littleEndian) { append(contentsOf: $0) }
    }

    mutating func appendBigEndian<T: FixedWidthInteger>(_ value: T) {
        Swift.withUnsafeBytes(of: value.bigEndian) { append(contentsOf: $0) }
    }
}
