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

func boltPath() -> NSBezierPath {
    let path = NSBezierPath()
    path.move(to: point(610, 170))
    path.line(to: point(330, 580))
    path.line(to: point(495, 580))
    path.line(to: point(425, 860))
    path.line(to: point(705, 440))
    path.line(to: point(535, 440))
    path.close()
    path.lineJoinStyle = .round
    path.lineWidth = 36
    return path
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

    let bolt = boltPath()
    let boltGradient = NSGradient(starting: color(0xFFD60A), ending: color(0xFF9500))!
    boltGradient.draw(in: bolt, angle: -90)
    color(0xFFB800).setStroke()
    bolt.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

func drawBoltLayer() -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(canvas), pixelsHigh: Int(canvas),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let bolt = boltPath()
    NSGradient(starting: color(0xFFD60A), ending: color(0xFF9500))!.draw(in: bolt, angle: -90)
    color(0xFFB800).setStroke()
    bolt.stroke()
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
write(drawBoltLayer(), to: "\(outputDirectory)/AppIcon.icon/Assets/bolt.png")
