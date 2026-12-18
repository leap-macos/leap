import AppKit

let canvas: CGFloat = 1024

func color(_ hex: UInt32) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1)
}

func point(_ x: CGFloat, _ y: CGFloat) -> NSPoint {
    NSPoint(x: x, y: canvas - y)
}

let springTop = color(0x4AA8FF)
let springBottom = color(0x1559D6)

func springOutline() -> CGPath {
    let corners: [(CGFloat, CGFloat)] = [
        (290, 792), (734, 712), (290, 632), (734, 552), (290, 472), (734, 392), (290, 312), (734, 232),
    ]
    let line = CGMutablePath()
    line.addLines(between: corners.map { CGPoint(x: $0.0, y: canvas - $0.1) })
    return line.copy(strokingWithWidth: 80, lineCap: .round, lineJoin: .round, miterLimit: 10)
}

func drawSpring() {
    let context = NSGraphicsContext.current!.cgContext
    context.saveGState()
    context.addPath(springOutline())
    context.clip()
    let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [springTop.cgColor, springBottom.cgColor] as CFArray,
                              locations: [0, 1])!
    context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: canvas - 190),
                               end: CGPoint(x: 0, y: canvas - 834), options: [])
    context.restoreGState()
}

func drawIcon(background: [NSColor], border: NSColor) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(canvas), pixelsHigh: Int(canvas),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let squircle = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
    shadow.shadowOffset = NSSize(width: 0, height: -12)
    shadow.shadowBlurRadius = 24
    shadow.set()
    background[0].setFill()
    squircle.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGradient(colors: background)!.draw(in: squircle, angle: -90)
    border.setStroke()
    squircle.lineWidth = 4
    squircle.stroke()

    drawSpring()

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

func drawSpringLayer() -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(canvas), pixelsHigh: Int(canvas),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    drawSpring()
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

func write(_ rep: NSBitmapImageRep, to path: String) {
    let data = rep.representation(using: .png, properties: [:])!
    try! data.write(to: URL(fileURLWithPath: path))
}

let outputDirectory = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "assets"
write(drawIcon(background: [color(0xFFFFFF), color(0xF1F1F1)], border: color(0xE2E2E2)),
      to: "\(outputDirectory)/AppIcon-light.png")
write(drawIcon(background: [color(0x2C2C2E), color(0x0A0A0A)], border: color(0x3A3A3C)),
      to: "\(outputDirectory)/AppIcon-dark.png")
write(drawSpringLayer(), to: "\(outputDirectory)/AppIcon.icon/Assets/spring.png")
