import Cocoa

enum SpringIcon {
    private static let size = NSSize(width: 16, height: 16)
    private static let corners: [NSPoint] = [
        NSPoint(x: 3, y: 1.5), NSPoint(x: 13, y: 3.5), NSPoint(x: 3, y: 5.5), NSPoint(x: 13, y: 7.5),
        NSPoint(x: 3, y: 9.5), NSPoint(x: 13, y: 11.5), NSPoint(x: 3, y: 13.5), NSPoint(x: 13, y: 15),
    ]

    static func image(dimmed: Bool, description: String) -> NSImage {
        let image = NSImage(size: size, flipped: false) { _ in
            let path = NSBezierPath()
            path.move(to: corners[0])
            corners.dropFirst().forEach { path.line(to: $0) }
            path.lineWidth = 2
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            NSColor.black.withAlphaComponent(dimmed ? 0.35 : 1).setStroke()
            path.stroke()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = description
        return image
    }
}
