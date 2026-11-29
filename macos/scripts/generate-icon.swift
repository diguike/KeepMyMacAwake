import AppKit

// Draws the app icon for every iconset size: the avatar-orange rounded square with the white brand cup
// (no saucer, two wisps of steam). Geometry follows the 1024-unit SVG source, brand-app-icon.svg.
let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
let sizes = [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)]

/// SVG arc from the current point to `end`, for circular arcs in the y-down space the cup is drawn in.
func addArc(_ path: CGMutablePath, to end: CGPoint, radius: CGFloat, sweep: Bool) {
    let start = path.currentPoint
    let dx = end.x - start.x, dy = end.y - start.y
    let distance = (dx * dx + dy * dy).squareRoot()
    let height = max(0, radius * radius - distance * distance / 4).squareRoot()
    // Small arcs only: the centre lies on the side given by the sweep direction.
    let sign: CGFloat = sweep ? 1 : -1
    let center = CGPoint(x: (start.x + end.x) / 2 + sign * height / distance * (start.y - end.y),
                         y: (start.y + end.y) / 2 + sign * height / distance * (end.x - start.x))
    path.addArc(center: center, radius: radius, startAngle: atan2(start.y - center.y, start.x - center.x),
                endAngle: atan2(end.y - center.y, end.x - center.x), clockwise: !sweep)
}

for (size, scale) in sizes {
    let pixels = size * scale
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let context = NSGraphicsContext.current!.cgContext
    context.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    let background = NSBezierPath(roundedRect: NSRect(x: 56, y: 56, width: 912, height: 912), xRadius: 210, yRadius: 210)
    func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor { NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: 1) }
    NSGradient(starting: rgb(0xEE, 0x4F, 0x16), ending: rgb(0xFF, 0x8C, 0x4E))!.draw(in: background, angle: 75)
    NSColor(white: 1, alpha: 0.18).setStroke(); background.lineWidth = 3; background.stroke()

    // The cup, in SVG coordinates (y down). At 16 and 32 pixels it is drawn larger and without steam,
    // which would be thinner than a pixel there.
    let small = pixels <= 32
    context.translateBy(x: 0, y: 1024); context.scaleBy(x: 1, y: -1)
    let cupScale: CGFloat = small ? 1.42 : 1.12
    context.translateBy(x: 512, y: 512); context.scaleBy(x: cupScale, y: cupScale)
    context.translateBy(x: -556, y: small ? -565 : -482)
    let white = NSColor.white.cgColor
    context.setLineCap(.round); context.setLineJoin(.round)

    let body = CGMutablePath()
    body.move(to: CGPoint(x: 318, y: 430)); body.addLine(to: CGPoint(x: 694, y: 430)); body.addLine(to: CGPoint(x: 676, y: 606))
    addArc(body, to: CGPoint(x: 573, y: 700), radius: 104, sweep: true)
    body.addLine(to: CGPoint(x: 439, y: 700))
    addArc(body, to: CGPoint(x: 336, y: 606), radius: 104, sweep: true)
    body.closeSubpath()
    context.setFillColor(white); context.setStrokeColor(white); context.setLineWidth(20)
    context.addPath(body); context.drawPath(using: .fillStroke)

    let handle = CGMutablePath()
    handle.move(to: CGPoint(x: 690, y: 484)); handle.addLine(to: CGPoint(x: 724, y: 484))
    handle.addArc(center: CGPoint(x: 724, y: 560), radius: 76, startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: false)
    handle.addLine(to: CGPoint(x: 676, y: 636))
    context.setLineWidth(small ? 52 : 44); context.addPath(handle); context.strokePath()

    if !small {
        let steam = CGMutablePath()
        steam.move(to: CGPoint(x: 452, y: 372))
        steam.addCurve(to: CGPoint(x: 452, y: 280), control1: CGPoint(x: 418, y: 342), control2: CGPoint(x: 482, y: 314))
        steam.move(to: CGPoint(x: 572, y: 372))
        steam.addCurve(to: CGPoint(x: 572, y: 248), control1: CGPoint(x: 532, y: 334), control2: CGPoint(x: 610, y: 294))
        context.setStrokeColor(NSColor(white: 1, alpha: 0.92).cgColor); context.setLineWidth(34)
        context.addPath(steam); context.strokePath()
    }
    NSGraphicsContext.restoreGraphicsState()
    let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
    try bitmap.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(name))
}
