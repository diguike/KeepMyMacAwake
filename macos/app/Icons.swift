import SwiftUI
import AppKit

/// The app's own icon family. UI glyphs are drawn on a 16-unit grid with a 1-unit stroke whose centres sit on
/// half units, so a 16 pt icon has whole-pixel lines; the menu bar cup uses an 18-unit grid and a 1.5 stroke.
/// Path data is the same as the SVG sources used by the website, so the two stay in step.
struct Glyph {
    struct Layer {
        let path: CGPath
        var fill = false
        var stroke = true
        var opacity: Double = 1
        var lineWidth: CGFloat? = nil
    }
    let grid: CGFloat
    let lineWidth: CGFloat
    let layers: [Layer]

    private static func line(_ d: String, opacity: Double = 1, width: CGFloat? = nil) -> Layer {
        Layer(path: SVGPath.parse(d), opacity: opacity, lineWidth: width)
    }
    /// Filled and outlined, as the solid variants are in the SVG sources.
    private static func solid(_ d: String) -> Layer { Layer(path: SVGPath.parse(d), fill: true) }
    /// Filled only: small dots and blocks inside an outline.
    private static func dot(_ d: String) -> Layer { Layer(path: SVGPath.parse(d), fill: true, stroke: false) }
    private static func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> String {
        "M\(x + r) \(y)h\(w - 2 * r)a\(r) \(r) 0 0 1 \(r) \(r)v\(h - 2 * r)a\(r) \(r) 0 0 1 \(-r) \(r)h\(-(w - 2 * r))a\(r) \(r) 0 0 1 \(-r) \(-r)v\(-(h - 2 * r))a\(r) \(r) 0 0 1 \(r) \(-r)z"
    }
    private static func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> String {
        "M\(cx - r) \(cy)a\(r) \(r) 0 1 0 \(2 * r) 0a\(r) \(r) 0 1 0 \(-2 * r) 0z"
    }
    private static func ui(_ layers: Layer...) -> Glyph { Glyph(grid: 16, lineWidth: 1, layers: layers) }
    private static func menuBar(_ layers: Layer...) -> Glyph { Glyph(grid: 18, lineWidth: 1.5, layers: layers) }

    // Brand cup, menu bar size: empty, full with steam, and with an exclamation mark.
    private static let cupBody = "M4.75 6.75h6.5v4.5a3 3 0 0 1-3 3h-.5a3 3 0 0 1-3-3z"
    private static let cupHandle = "M11.25 8.75h1.25a1.75 1.75 0 0 1 0 3.5h-1.25"
    private static let cupSteam = "M6.5 2.5c-.8.7.8 1.3 0 2M9.5 1.25c-1 1 .9 2.1 0 3.25"
    static let cupOff = menuBar(line(cupBody), line(cupHandle))
    static let cupOn = menuBar(solid(cupBody), line(cupHandle), line(cupSteam, width: 1.25))
    static let cupAlert = menuBar(line(cupBody), line(cupHandle), dot(rect(7, 8.25, 2, 2.75, 1)), dot(circle(8, 12.25, 0.9)))

    // Scenes.
    private static let sunRays = "M7.5 1v1.5M7.5 12.5V14M1 7.5h1.5M12.5 7.5H14M2.9 2.9l1.05 1.05M11.05 11.05l1.05 1.05M2.9 12.1l1.05-1.05M11.05 3.95l1.05-1.05"
    private static let moonPath = "M13 9.7A5.5 5.5 0 1 1 6.3 3a5.05 5.05 0 0 0 6.7 6.7z"
    static let sun = ui(line(circle(7.5, 7.5, 3)), line(sunRays))
    static let sunFilled = ui(solid(circle(7.5, 7.5, 3)), line(sunRays))
    static let moon = ui(line(moonPath))
    static let moonFilled = ui(solid(moonPath))
    // Closed lid: the familiar laptop outline with its screen faded out, above the closed body.
    private static let ghostScreen = "M3.5 9.5v-5a1 1 0 0 1 1-1h7a1 1 0 0 1 1 1v5"
    private static let closedBody = rect(1.5, 9.5, 13, 4, 1.5)
    private static let closedSeam = "M4.5 11.5h10"
    private static let smallMoon: CGPath = {
        var transform = CGAffineTransform(translationX: 3.6, y: 1.4).scaledBy(x: 0.6, y: 0.6)
        return SVGPath.parse(moonPath).copy(using: &transform) ?? SVGPath.parse(moonPath)
    }()
    private static let smallBattery = rect(4.5, 3.5, 6, 4, 1)
    static let lidClosed = ui(line(ghostScreen, opacity: 0.4), line(closedBody), line(closedSeam))
    static let lidNight = ui(Layer(path: smallMoon), line(closedBody), line(closedSeam))
    static let lidNightFilled = ui(Layer(path: smallMoon, fill: true), solid(closedBody))
    static let lidTravel = ui(line(smallBattery), line("M12 5v1"), line("M6.5 5.5h1.5"), line(closedBody), line(closedSeam))
    static let lidTravelFilled = ui(solid(smallBattery), line("M12 5v1"), solid(closedBody))

    // Readings and rows.
    static let bolt = ui(line("M9.5 1.5 4.5 8.5h3l-1 6 5-7h-3z"))
    static let battery = ui(line(rect(1.5, 4.5, 11, 6, 1.5)), line("M14.5 6.5v2"), dot(rect(3, 6, 5, 3, 0.5)))
    static let wifi = ui(line("M1.64 7.14a9 9 0 0 1 12.72 0"), line("M3.76 9.26a6 6 0 0 1 8.48 0"), line("M5.88 11.38a3 3 0 0 1 4.24 0"), dot(circle(8, 13, 1)))
    static let thermo = ui(line("M6.5 10V3a1.5 1.5 0 0 1 3 0v7a2.5 2.5 0 1 1-3 0z"), dot(circle(8, 12, 1)))
    static let screen = ui(line(rect(1.5, 2.5, 13, 8, 1.5)), dot("M7 10.5h2v2.5h-2z"), line("M5.5 13.5h5"))
    static let hourglass = ui(line("M4.5 2.5h7M4.5 13.5h7"), line("M5.5 2.5V5l5 6v2.5M10.5 2.5V5l-5 6v2.5"))
    static let history = ui(line("M2.5 8.5a6 6 0 1 0 1.76-4.24L2.5 6"), line("M2.5 3.5V6H5"), line("M8.5 5.5v3l2 1.5"))
    static let helper = ui(line("M8 1.5l5.5 3.25v6.5L8 14.5l-5.5-3.25v-6.5z"), line(circle(8, 8, 2.5)))
    static let lock = ui(line(rect(3.5, 7.5, 9, 6, 1.5)), line("M5.5 7.5V5a2.5 2.5 0 0 1 5 0v2.5"))
    static let warning = ui(line("M7.5 2l6 11.5h-12z"), line("M7.5 6.5V10"), dot(circle(7.5, 11.6, 0.7)))
    static let info = ui(line(circle(7.5, 7.5, 6)), line("M7.5 7v3.5"), dot(circle(7.5, 4.6, 0.7)))
    static let check = ui(line("M3 8.5l3.5 3.5L13 4.5"))

    // Actions.
    static let play = ui(dot("M5 3.3v9.4a.8.8 0 0 0 1.23.68l7.3-4.7a.8.8 0 0 0 0-1.36l-7.3-4.7A.8.8 0 0 0 5 3.3z"))
    static let stop = ui(dot(rect(4, 4, 8, 8, 2)))
    static let undo = ui(line("M5.5 3.5l-3 3 3 3"), line("M2.5 6.5H10a3.5 3.5 0 0 1 0 7H6.5"))
    static let settings = ui(line("M1.5 5.5h7M12.5 5.5h2M1.5 10.5h2M7.5 10.5h7"), line(circle(10.5, 5.5, 2)), line(circle(5.5, 10.5, 2)))
    static let window = ui(line(rect(1.5, 2.5, 13, 11, 2)), line("M1.5 5.5h13"))
    static let more = ui(dot(circle(3, 8, 1)), dot(circle(8, 8, 1)), dot(circle(13, 8, 1)))
}

/// Draws a glyph in the current foreground style.
struct Icon: View {
    let glyph: Glyph
    var size: CGFloat = 16
    init(_ glyph: Glyph, size: CGFloat = 16) { self.glyph = glyph; self.size = size }
    var body: some View {
        let scale = size / glyph.grid
        ZStack {
            ForEach(Array(glyph.layers.enumerated()), id: \.offset) { _, layer in
                let shape = GlyphShape(path: Path(layer.path), grid: glyph.grid)
                ZStack {
                    if layer.fill { shape.fill() }
                    if layer.stroke {
                        shape.stroke(style: StrokeStyle(lineWidth: (layer.lineWidth ?? glyph.lineWidth) * scale, lineCap: .round, lineJoin: .round))
                    }
                }
                .opacity(layer.opacity)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private struct GlyphShape: Shape {
    let path: Path
    let grid: CGFloat
    func path(in rect: CGRect) -> Path {
        path.applying(CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: rect.width / grid, y: rect.height / grid))
    }
}

/// Menu bar status images: template images, so the system colours them for light and dark menu bars.
/// The three states differ in shape, not only in fill.
enum MenuBarIcon {
    static let off = image(Glyph.cupOff)
    static let on = image(Glyph.cupOn)
    static let alert = image(Glyph.cupAlert)

    static func image(_ glyph: Glyph) -> NSImage {
        let image = NSImage(size: NSSize(width: glyph.grid, height: glyph.grid), flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.setLineCap(.round); context.setLineJoin(.round)
            context.setStrokeColor(NSColor.black.cgColor); context.setFillColor(NSColor.black.cgColor)
            for layer in glyph.layers {
                context.setAlpha(layer.opacity)
                context.setLineWidth(layer.lineWidth ?? glyph.lineWidth)
                if layer.fill { context.addPath(layer.path); context.fillPath() }
                if layer.stroke { context.addPath(layer.path); context.strokePath() }
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}

/// The subset of SVG path data the icon sources use: M L H V C Q A Z in both cases, circular arcs only.
enum SVGPath {
    static func parse(_ d: String) -> CGPath {
        let path = CGMutablePath()
        var scanner = Tokens(d)
        var command: Character = "M"
        var current = CGPoint.zero, start = CGPoint.zero
        while let next = scanner.nextCommand(or: command) {
            command = next
            let relative = command.isLowercase
            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
            }
            switch command.lowercased() {
            case "m":
                guard let x = scanner.number(), let y = scanner.number() else { return path }
                current = point(x, y); start = current; path.move(to: current)
                // Further coordinate pairs after a move are lines.
                command = relative ? "l" : "L"
            case "l":
                guard let x = scanner.number(), let y = scanner.number() else { return path }
                current = point(x, y); path.addLine(to: current)
            case "h":
                guard let x = scanner.number() else { return path }
                current = CGPoint(x: relative ? current.x + x : x, y: current.y); path.addLine(to: current)
            case "v":
                guard let y = scanner.number() else { return path }
                current = CGPoint(x: current.x, y: relative ? current.y + y : y); path.addLine(to: current)
            case "c":
                guard let x1 = scanner.number(), let y1 = scanner.number(), let x2 = scanner.number(), let y2 = scanner.number(),
                      let x = scanner.number(), let y = scanner.number() else { return path }
                let end = point(x, y)
                path.addCurve(to: end, control1: point(x1, y1), control2: point(x2, y2)); current = end
            case "q":
                guard let x1 = scanner.number(), let y1 = scanner.number(), let x = scanner.number(), let y = scanner.number() else { return path }
                let end = point(x, y)
                path.addQuadCurve(to: end, control: point(x1, y1)); current = end
            case "a":
                guard let radius = scanner.number(), scanner.number() != nil, scanner.number() != nil,
                      let large = scanner.number(), let sweep = scanner.number(),
                      let x = scanner.number(), let y = scanner.number() else { return path }
                let end = point(x, y)
                addArc(to: path, from: current, to: end, radius: radius, large: large != 0, sweep: sweep != 0); current = end
            case "z":
                path.closeSubpath(); current = start
            default:
                return path
            }
        }
        return path
    }

    /// Endpoint to centre form for a circular arc (SVG 1.1, F.6.5), in the y-down space the glyphs are drawn in.
    private static func addArc(to path: CGMutablePath, from: CGPoint, to: CGPoint, radius: CGFloat, large: Bool, sweep: Bool) {
        let dx = to.x - from.x, dy = to.y - from.y
        let distance = (dx * dx + dy * dy).squareRoot()
        guard distance > 0, radius > 0 else { path.addLine(to: to); return }
        let r = max(radius, distance / 2)
        let height = max(0, r * r - distance * distance / 4).squareRoot()
        let sign: CGFloat = large != sweep ? 1 : -1
        let center = CGPoint(x: (from.x + to.x) / 2 + sign * height / distance * (from.y - to.y),
                             y: (from.y + to.y) / 2 + sign * height / distance * (to.x - from.x))
        let startAngle = atan2(from.y - center.y, from.x - center.x), endAngle = atan2(to.y - center.y, to.x - center.x)
        // Sweep 1 is the direction of increasing angle, which Core Graphics calls counter-clockwise.
        path.addArc(center: center, radius: r, startAngle: startAngle, endAngle: endAngle, clockwise: !sweep)
    }

    private struct Tokens {
        private let characters: [Character]
        private var index = 0
        init(_ text: String) { characters = Array(text) }
        private mutating func skipSeparators() {
            while index < characters.count, characters[index] == " " || characters[index] == "," || characters[index].isNewline { index += 1 }
        }
        /// The next command letter, or `previous` when numbers continue the last command; nil at the end.
        mutating func nextCommand(or previous: Character) -> Character? {
            skipSeparators()
            guard index < characters.count else { return nil }
            if characters[index].isLetter { defer { index += 1 }; return characters[index] }
            // A closed path has no implicit repeat.
            return previous.lowercased() == "z" ? nil : previous
        }
        mutating func number() -> CGFloat? {
            skipSeparators()
            var text = ""
            var seenDot = false
            while index < characters.count {
                let character = characters[index]
                if character.isNumber { text.append(character) }
                else if character == ".", !seenDot { seenDot = true; text.append(character) }
                else if character == "-" || character == "+", text.isEmpty { text.append(character) }
                else { break }
                index += 1
            }
            return Double(text).map { CGFloat($0) }
        }
    }
}
