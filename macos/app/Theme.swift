import SwiftUI
import AppKit
import AwakeCore

/// Shared look for the control window and the menu bar panel: a neutral page with white cards, one cool slate
/// status card, and the avatar orange for the main action, selection, switches and the session meter.
enum AwakeStyle {
    private static func dynamicNS(_ name: String, light: NSColor, dark: NSColor) -> NSColor {
        NSColor(name: NSColor.Name(name)) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light }
    }
    private static func dynamic(_ name: String, light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: dynamicNS(name, light: light, dark: dark))
    }
    static func rgb(_ hex: UInt32, alpha: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }
    // Text. Every pairing with the surfaces below is at least 4.5:1, including 11 pt captions.
    static let ink = dynamic("AwakeInk", light: rgb(0x1C1D21), dark: rgb(0xF2F3F5))
    static let text2 = dynamic("AwakeText2", light: rgb(0x4E535C), dark: rgb(0xB4B8C0))
    static let text3 = dynamic("AwakeText3", light: rgb(0x5B616C), dark: rgb(0x9CA1AB))
    // Surfaces: page < card < raised control, plus the recessed well.
    /// Page color, also the control window's background so the transparent title bar matches the page.
    static let pageNS = dynamicNS("AwakePage", light: rgb(0xF3F4F6), dark: rgb(0x1A1B1E))
    static let page = Color(nsColor: pageNS)
    static let card = dynamic("AwakeCard", light: .white, dark: rgb(0x25272B))
    static let cardEdge = dynamic("AwakeCardEdge", light: rgb(0x181C24, alpha: 0.13), dark: rgb(0xFFFFFF, alpha: 0.10))
    static let cardHighlight = dynamic("AwakeCardHighlight", light: rgb(0xFFFFFF, alpha: 0), dark: rgb(0xFFFFFF, alpha: 0.05))
    static let raisedTop = dynamic("AwakeRaisedTop", light: .white, dark: rgb(0x444850))
    static let raisedBottom = dynamic("AwakeRaisedBottom", light: rgb(0xFAFBFC), dark: rgb(0x3A3E45))
    static let raisedEdge = dynamic("AwakeRaisedEdge", light: rgb(0x181C24, alpha: 0.14), dark: rgb(0x000000, alpha: 0.5))
    static let well = dynamic("AwakeWell", light: rgb(0x181C24, alpha: 0.06), dark: rgb(0x000000, alpha: 0.28))
    static let wellEdge = dynamic("AwakeWellEdge", light: rgb(0x181C24, alpha: 0.07), dark: rgb(0xFFFFFF, alpha: 0.06))
    static let hairline = dynamic("AwakeHairline", light: rgb(0x181C24, alpha: 0.08), dark: rgb(0xFFFFFF, alpha: 0.08))
    static let divider = dynamic("AwakeDivider", light: rgb(0x181C24, alpha: 0.14), dark: rgb(0xFFFFFF, alpha: 0.14))
    static let shadowContact = dynamic("AwakeShadowContact", light: rgb(0x181C24, alpha: 0.06), dark: rgb(0x000000, alpha: 0.30))
    static let shadowKey = dynamic("AwakeShadowKey", light: rgb(0x181C24, alpha: 0.06), dark: rgb(0x000000, alpha: 0.22))
    // Status card: cool slate, or a red tint while sleep settings are not restored.
    static let heroTop = dynamic("AwakeHeroTop", light: rgb(0xEDF0F4), dark: rgb(0x2C323C))
    static let heroBottom = dynamic("AwakeHeroBottom", light: rgb(0xE1E6ED), dark: rgb(0x252A33))
    static let heroEdge = dynamic("AwakeHeroEdge", light: rgb(0x181C24, alpha: 0.16), dark: rgb(0xFFFFFF, alpha: 0.13))
    static let heroHighlight = dynamic("AwakeHeroHighlight", light: rgb(0xFFFFFF, alpha: 0.85), dark: rgb(0xFFFFFF, alpha: 0.09))
    static let dangerTop = dynamic("AwakeDangerTop", light: rgb(0xFDEFEC), dark: rgb(0x3D2222))
    static let dangerBottom = dynamic("AwakeDangerBottom", light: rgb(0xFBE0DB), dark: rgb(0x301B1B))
    static let dangerEdge = dynamic("AwakeDangerEdge", light: rgb(0xC4281C, alpha: 0.32), dark: rgb(0xFF8F84, alpha: 0.30))
    static let badge = dynamic("AwakeBadge", light: rgb(0xFFFFFF, alpha: 0.62), dark: rgb(0xFFFFFF, alpha: 0.07))
    static let badgeEdge = dynamic("AwakeBadgeEdge", light: rgb(0x181C24, alpha: 0.20), dark: rgb(0xFFFFFF, alpha: 0.24))
    static let tickOff = dynamic("AwakeTickOff", light: rgb(0x181C24, alpha: 0.15), dark: rgb(0xFFFFFF, alpha: 0.17))
    // Brand orange from the author's avatar. Text on it is dark gray (5.3:1 or better); white would be 2.9:1.
    static let brandNS = rgb(0xFF6A2B)
    static let brand = Color(nsColor: brandNS)
    static let brandTop = Color(nsColor: rgb(0xFF8346))
    static let brandBottom = Color(nsColor: rgb(0xFA5A1C))
    static let onBrand = Color(nsColor: rgb(0x1C1D21))
    /// Switches and selection outlines: 3:1 or better against the card.
    static let brandLine = dynamic("AwakeBrandLine", light: rgb(0xEE5A1D), dark: rgb(0xFF6A2B))
    static let brandHalo = dynamic("AwakeBrandHalo", light: rgb(0xFF6A2B, alpha: 0.15), dark: rgb(0xFF6A2B, alpha: 0.22))
    /// Warning text and unknown values.
    static let warning = dynamic("AwakeWarning", light: rgb(0xAD3C08), dark: rgb(0xFF9A6B))
    static let warningTint = dynamic("AwakeWarningTint", light: rgb(0xFF6A2B, alpha: 0.13), dark: rgb(0xFF6A2B, alpha: 0.18))
    static let danger = dynamic("AwakeDanger", light: rgb(0xC4281C), dark: rgb(0xFF8F84))
    static let switchOff = dynamic("AwakeSwitchOff", light: rgb(0x858A94), dark: rgb(0x787E88))
    static let knobBottom = dynamic("AwakeKnobBottom", light: rgb(0xF2F3F5), dark: rgb(0xE6E8EC))
    // Stop is a slate button in light mode and inverts to a light one in dark mode.
    static let stopTop = dynamic("AwakeStopTop", light: rgb(0x464C58), dark: rgb(0xF2F3F5))
    static let stopBottom = dynamic("AwakeStopBottom", light: rgb(0x2B3039), dark: rgb(0xCDD2DA))
    static let onStop = dynamic("AwakeOnStop", light: .white, dark: rgb(0x1C1D21))
    static let stopEdge = dynamic("AwakeStopEdge", light: rgb(0x10141C, alpha: 0.7), dark: rgb(0x000000, alpha: 0.5))
    static let secondaryTop = dynamic("AwakeSecondaryTop", light: .white, dark: rgb(0x3F434A))
    static let secondaryBottom = dynamic("AwakeSecondaryBottom", light: rgb(0xF6F7F9), dark: rgb(0x33363C))
    static let secondaryEdge = dynamic("AwakeSecondaryEdge", light: rgb(0x181C24, alpha: 0.20), dark: rgb(0x000000, alpha: 0.55))
    static let disabledFill = dynamic("AwakeDisabledFill", light: rgb(0xE4E6EA), dark: rgb(0x303338))
    static let disabledText = dynamic("AwakeDisabledText", light: rgb(0x6F747E), dark: rgb(0x8E939C))

    /// Scenes in display order, with the outline glyph and the solid one used when selected.
    static let scenes: [(name: String, glyph: Glyph, selected: Glyph)] = [
        ("日常", .sun, .sunFilled), ("夜间", .moon, .moonFilled),
        ("接电合盖", .lidNight, .lidNightFilled), ("有网时", .lidTravel, .lidTravelFilled)
    ]
}

extension View {
    /// Card: white surface with a hairline, a contact shadow and a soft key shadow.
    func awakeCard(radius: CGFloat = 14) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return background {
            shape.fill(AwakeStyle.card)
                .shadow(color: AwakeStyle.shadowContact, radius: 0.75, y: 1)
                .shadow(color: AwakeStyle.shadowKey, radius: 6, y: 4)
        }
        .overlay(shape.strokeBorder(LinearGradient(colors: [AwakeStyle.cardHighlight, .clear], startPoint: .top, endPoint: .center), lineWidth: 1))
        .overlay(shape.strokeBorder(AwakeStyle.cardEdge, lineWidth: 0.5))
    }

    /// Status card: slate gradient with a lit top edge; red-tinted while recovery is pending.
    func awakeHero(radius: CGFloat = 16, danger: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let colors = danger ? [AwakeStyle.dangerTop, AwakeStyle.dangerBottom] : [AwakeStyle.heroTop, AwakeStyle.heroBottom]
        return background {
            shape.fill(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom))
                .shadow(color: AwakeStyle.shadowContact, radius: 1, y: 1)
                .shadow(color: AwakeStyle.shadowKey, radius: 8, y: 6)
        }
        .overlay(shape.strokeBorder(LinearGradient(colors: [AwakeStyle.heroHighlight, .clear], startPoint: .top, endPoint: .center), lineWidth: 1))
        .overlay(shape.strokeBorder(danger ? AwakeStyle.dangerEdge : AwakeStyle.heroEdge, lineWidth: 0.5))
    }

    /// Recessed track for segmented pickers and inset notes.
    func awakeWell(radius: CGFloat = 9) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return background(AwakeStyle.well, in: shape).overlay(shape.strokeBorder(AwakeStyle.wellEdge, lineWidth: 0.5))
    }
}

/// Hairline between rows of a card.
struct RowDivider: View {
    var body: some View { Rectangle().fill(AwakeStyle.hairline).frame(height: 1).padding(.horizontal, 12) }
}

/// Small rounded mark with the brand cup, echoing the app icon without relying on the bundle.
struct AppMark: View {
    var size: CGFloat = 38
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
        shape.fill(LinearGradient(colors: [Color(nsColor: AwakeStyle.rgb(0xFF8A4C)), Color(nsColor: AwakeStyle.rgb(0xF2541B))],
                                  startPoint: .top, endPoint: .bottom))
            .overlay(shape.strokeBorder(Color.black.opacity(0.06), lineWidth: 0.5))
            // The cup with its handle sits right of centre on its grid; nudge it back.
            .overlay(Icon(.cupOn, size: size * 0.62).foregroundStyle(.white).offset(x: -size * 0.015, y: size * 0.02))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Segmented tick bar for the remaining share of a session. With no end time every tick is lit, but muted.
struct TickMeter: View {
    let progress: Double
    var unlimited = false
    var height: CGFloat = 16
    var body: some View {
        GeometryReader { geometry in
            let tick: CGFloat = 3, spacing: CGFloat = 3
            let count = max(8, Int((geometry.size.width + spacing) / (tick + spacing)))
            let filled = Int((progress * Double(count)).rounded(.up))
            HStack(spacing: spacing) {
                ForEach(0..<count, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(color(index: index, count: count, filled: filled))
                        .frame(width: tick)
                }
            }
        }
        .frame(height: height).accessibilityHidden(true)
    }
    private func color(index: Int, count: Int, filled: Int) -> Color {
        if unlimited { return AwakeStyle.brand.opacity(0.5) }
        guard index < filled else { return AwakeStyle.tickOff }
        let fraction = CGFloat(index) / CGFloat(max(1, count - 1))
        let start = AwakeStyle.rgb(0xFFA352), end = AwakeStyle.rgb(0xFF5F1F)
        return Color(nsColor: start.blended(withFraction: fraction, of: end) ?? end)
    }
}

/// Segmented picker: a recessed track with a raised selected segment.
struct PillPicker<Value: Hashable>: View {
    let options: [(value: Value, title: String)]
    @Binding var selection: Value
    /// Equal-width segments that fill the available width.
    var fill = false
    var segmentWidth: CGFloat? = nil
    @Environment(\.isEnabled) private var isEnabled
    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.value) { option in
                let selected = option.value == selection
                Button { selection = option.value } label: {
                    Text(option.title).font(.system(size: 12, weight: selected ? .semibold : .regular)).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.85)
                        .foregroundStyle(selected ? AwakeStyle.ink : AwakeStyle.text2)
                        .padding(.horizontal, fill || segmentWidth != nil ? 2 : 10)
                        .frame(width: segmentWidth).frame(maxWidth: fill ? .infinity : nil).frame(height: 26)
                        .background {
                            if selected {
                                let shape = RoundedRectangle(cornerRadius: 7, style: .continuous)
                                shape.fill(LinearGradient(colors: [AwakeStyle.raisedTop, AwakeStyle.raisedBottom], startPoint: .top, endPoint: .bottom))
                                    .shadow(color: .black.opacity(0.16), radius: 0.75, y: 1)
                                    .shadow(color: .black.opacity(0.08), radius: 2.5, y: 2)
                                    .overlay(shape.strokeBorder(AwakeStyle.raisedEdge, lineWidth: 0.5))
                            }
                        }
                        .contentShape(RoundedRectangle(cornerRadius: 7))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(2).awakeWell(radius: 9)
        .opacity(isEnabled ? 1 : 0.5)
    }
}

/// Plain icon button for headers; the label lives in the tooltip and for VoiceOver.
struct IconButton: View {
    let glyph: Glyph
    let label: String
    let action: () -> Void
    @State private var hovering = false
    var body: some View {
        Button(action: action) {
            Icon(glyph, size: 17).foregroundStyle(AwakeStyle.text2)
                .frame(width: 28, height: 28)
                .background(hovering ? AwakeStyle.well : .clear, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain).onHover { hovering = $0 }.help(label).accessibilityLabel(label)
    }
}

/// Drawn in SwiftUI so the actions look the same in every state and theme.
struct AwakeButtonStyle: ButtonStyle {
    enum Kind { case primary, stop, secondary, destructive }
    enum Size { case regular, compact, small }
    var kind: Kind = .primary
    var size: Size = .regular
    func makeBody(configuration: Configuration) -> some View { Surface(configuration: configuration, kind: kind, size: size) }

    private struct Surface: View {
        let configuration: ButtonStyleConfiguration
        let kind: Kind
        let size: Size
        @Environment(\.isEnabled) private var isEnabled
        @State private var hovering = false
        var body: some View {
            let radius: CGFloat = size == .regular ? 11 : size == .compact ? 10 : 7
            let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
            let pressed = configuration.isPressed
            configuration.label
                .font(.system(size: size == .regular ? 15 : size == .compact ? 14 : 12, weight: kind == .secondary ? .medium : .semibold))
                .monospacedDigit()
                .foregroundStyle(foreground)
                .padding(.horizontal, size == .small ? 12 : 14)
                .frame(height: size == .regular ? 44 : size == .compact ? 38 : 26)
                .background {
                    shape.fill(fill)
                        .shadow(color: isEnabled && !pressed ? contactShadow : .clear, radius: 1, y: 1)
                        .shadow(color: isEnabled && !pressed ? keyShadow : .clear, radius: size == .small ? 2 : hovering ? 9 : 7, y: size == .small ? 1 : hovering ? 7 : 5)
                }
                .overlay(shape.strokeBorder(LinearGradient(colors: [highlight, .clear], startPoint: .top, endPoint: .center), lineWidth: 1))
                .overlay(shape.strokeBorder(edge, lineWidth: 0.5))
                .overlay(shape.fill(Color.black.opacity(pressed ? 0.10 : 0)))
                .brightness(hovering && isEnabled && !pressed ? 0.03 : 0)
                .scaleEffect(pressed ? 0.985 : 1)
                .contentShape(shape)
                .onHover { hovering = $0 }
                .animation(.easeOut(duration: 0.12), value: pressed)
        }
        private var fill: AnyShapeStyle {
            guard isEnabled else { return AnyShapeStyle(AwakeStyle.disabledFill) }
            switch kind {
            case .primary: return AnyShapeStyle(LinearGradient(colors: [AwakeStyle.brandTop, AwakeStyle.brandBottom], startPoint: .top, endPoint: .bottom))
            case .stop: return AnyShapeStyle(LinearGradient(colors: [AwakeStyle.stopTop, AwakeStyle.stopBottom], startPoint: .top, endPoint: .bottom))
            case .secondary, .destructive: return AnyShapeStyle(LinearGradient(colors: [AwakeStyle.secondaryTop, AwakeStyle.secondaryBottom], startPoint: .top, endPoint: .bottom))
            }
        }
        private var foreground: Color {
            guard isEnabled else { return AwakeStyle.disabledText }
            switch kind {
            case .primary: return AwakeStyle.onBrand
            case .stop: return AwakeStyle.onStop
            case .secondary: return AwakeStyle.ink
            case .destructive: return AwakeStyle.danger
            }
        }
        private var highlight: Color {
            guard isEnabled else { return .clear }
            switch kind {
            case .primary: return .white.opacity(0.45)
            case .stop: return .white.opacity(0.16)
            case .secondary, .destructive: return AwakeStyle.cardHighlight
            }
        }
        private var edge: Color {
            guard isEnabled else { return AwakeStyle.hairline }
            switch kind {
            case .primary: return Color(nsColor: AwakeStyle.rgb(0xBE3C0A, alpha: 0.6))
            case .stop: return AwakeStyle.stopEdge
            case .secondary: return AwakeStyle.secondaryEdge
            case .destructive: return AwakeStyle.danger.opacity(0.45)
            }
        }
        private var contactShadow: Color {
            kind == .primary ? Color(nsColor: AwakeStyle.rgb(0xC8460A, alpha: 0.30)) : .black.opacity(kind == .stop ? 0.22 : 0.10)
        }
        private var keyShadow: Color {
            switch kind {
            case .primary: return AwakeStyle.brand.opacity(0.28)
            case .stop: return .black.opacity(0.18)
            case .secondary, .destructive: return .black.opacity(0.05)
            }
        }
    }
}

/// 38 x 22 switch drawn in SwiftUI. VoiceOver and the keyboard still see a standard toggle.
struct AwakeSwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View { Switch(configuration: configuration) }

    private struct Switch: View {
        let configuration: ToggleStyleConfiguration
        @Environment(\.isEnabled) private var isEnabled
        @State private var pressing = false
        var body: some View {
            let on = configuration.isOn
            Button { configuration.isOn.toggle() } label: {
                ZStack(alignment: on ? .trailing : .leading) {
                    Capsule().fill(on ? AnyShapeStyle(LinearGradient(colors: [Color(nsColor: AwakeStyle.rgb(0xF26021)), AwakeStyle.brandLine], startPoint: .top, endPoint: .bottom))
                                      : AnyShapeStyle(AwakeStyle.switchOff))
                        .overlay(Capsule().strokeBorder(LinearGradient(colors: [.black.opacity(0.22), .clear], startPoint: .top, endPoint: .center), lineWidth: 1))
                    Capsule().fill(LinearGradient(colors: [.white, AwakeStyle.knobBottom], startPoint: .top, endPoint: .bottom))
                        .shadow(color: .black.opacity(0.30), radius: 1, y: 1)
                        .shadow(color: .black.opacity(0.12), radius: 2, y: 2)
                        .frame(width: pressing ? 22 : 18, height: 18)
                        .padding(2)
                }
                .frame(width: 38, height: 22)
                .contentShape(Capsule())
            }
            .buttonStyle(PressReporter(pressing: $pressing))
            .opacity(isEnabled ? 1 : 0.45)
            .animation(.spring(response: 0.25, dampingFraction: 0.8), value: on)
            .animation(.easeOut(duration: 0.1), value: pressing)
            .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
        }
    }
    /// Lets the knob stretch while the switch is held down.
    private struct PressReporter: ButtonStyle {
        @Binding var pressing: Bool
        func makeBody(configuration: Configuration) -> some View {
            configuration.label.onChange(of: configuration.isPressed) { _, pressed in pressing = pressed }
        }
    }
}

/// Status dot: hollow when off, lit orange while running, a warning or red mark otherwise. Shape changes with state.
struct StatusDot: View {
    let phase: AppModel.Phase
    var blocked = false
    var body: some View {
        Group {
            switch phase {
            case .on:
                Circle().fill(LinearGradient(colors: [AwakeStyle.brandTop, AwakeStyle.brandBottom], startPoint: .top, endPoint: .bottom))
                    .frame(width: 8, height: 8)
                    .background(Circle().fill(AwakeStyle.brand.opacity(0.24)).frame(width: 14, height: 14))
                    .shadow(color: AwakeStyle.brand.opacity(0.55), radius: 4)
            case .off where !blocked:
                Circle().strokeBorder(AwakeStyle.text3, lineWidth: 1.5).frame(width: 8, height: 8)
            case .recovery:
                Icon(.warning, size: 14).foregroundStyle(AwakeStyle.danger)
            default:
                Icon(.warning, size: 14).foregroundStyle(AwakeStyle.warning)
            }
        }
        .frame(width: 14, height: 14).accessibilityHidden(true)
    }
}

/// Whether the lid may be closed, as a fixed badge on the status card: outline for "keep open", solid for "may close".
struct ModeBadge: View {
    enum Kind { case keepOpen, mayClose, notReady }
    let kind: Kind
    var body: some View {
        Text(title).font(.system(size: 11, weight: .semibold)).lineLimit(1).fixedSize()
            .foregroundStyle(foreground)
            .padding(.horizontal, 9).frame(height: 22)
            .background(background, in: Capsule())
            .overlay { edge }
            .help(help).accessibilityLabel(help)
    }
    private var title: String {
        switch kind {
        case .keepOpen: return "需开盖"
        case .mayClose: return "可合盖"
        case .notReady: return "合盖未就绪"
        }
    }
    private var help: String {
        switch kind {
        case .keepOpen: return "可以锁屏，请勿合盖。合盖后会正常睡眠"
        case .mayClose: return "可以合盖。请放在通风处，不要放进包里"
        case .notReady: return "请确认后台组件已连接，并开始保持唤醒后再合盖"
        }
    }
    private var foreground: Color {
        switch kind {
        case .keepOpen: return AwakeStyle.text2
        case .mayClose: return AwakeStyle.onStop
        case .notReady: return AwakeStyle.warning
        }
    }
    private var background: AnyShapeStyle {
        switch kind {
        case .keepOpen: return AnyShapeStyle(AwakeStyle.badge)
        case .mayClose: return AnyShapeStyle(LinearGradient(colors: [AwakeStyle.stopTop, AwakeStyle.stopBottom], startPoint: .top, endPoint: .bottom))
        case .notReady: return AnyShapeStyle(Color.clear)
        }
    }
    @ViewBuilder private var edge: some View {
        switch kind {
        case .keepOpen: Capsule().strokeBorder(AwakeStyle.badgeEdge, lineWidth: 0.5)
        case .mayClose: Capsule().strokeBorder(AwakeStyle.stopEdge, lineWidth: 0.5)
        case .notReady: Capsule().strokeBorder(AwakeStyle.warning, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
        }
    }
}

/// A live reading next to its rule. Unknown values say so and are outlined; a value that breaks the rule is tinted.
struct Reading: View {
    let text: String
    var warning = false
    var dimmed = false
    var body: some View {
        let unknown = text.contains("未知")
        if unknown || warning {
            HStack(spacing: 4) {
                Icon(.warning, size: 12)
                Text(text).font(.system(size: 12, weight: .semibold)).monospacedDigit().lineLimit(1)
            }
            .foregroundStyle(AwakeStyle.warning)
            .padding(.leading, 6).padding(.trailing, 8).frame(height: 20)
            .background(unknown ? Color.clear : AwakeStyle.warningTint, in: Capsule())
            .overlay { if unknown { Capsule().strokeBorder(AwakeStyle.warning, style: StrokeStyle(lineWidth: 1, dash: [3, 2])) } }
        } else {
            Text(text).font(.system(size: 12)).monospacedDigit().lineLimit(1)
                .foregroundStyle(dimmed ? AwakeStyle.text3 : AwakeStyle.text2)
        }
    }
}

/// Small outlined tag, e.g. 未启用.
struct Tag: View {
    let text: String
    var body: some View {
        Text(text).font(.system(size: 11)).foregroundStyle(AwakeStyle.text3)
            .padding(.horizontal, 7).frame(height: 18)
            .overlay(Capsule().strokeBorder(AwakeStyle.text3.opacity(0.55), lineWidth: 0.5))
    }
}

/// An explanation kept out of the layout: shown on hover, and in a popover on click.
struct InfoButton: View {
    let text: String
    var label = "说明"
    @State private var showing = false
    var body: some View {
        Button { showing.toggle() } label: {
            Icon(.info, size: 15).foregroundStyle(AwakeStyle.text3).frame(width: 24, height: 24).contentShape(Rectangle())
        }
        .buttonStyle(.plain).help(text).accessibilityLabel(label).accessibilityHint(text)
        .popover(isPresented: $showing, arrowEdge: .bottom) {
            Text(text).font(.system(size: 12)).foregroundStyle(AwakeStyle.ink)
                .fixedSize(horizontal: false, vertical: true).frame(width: 240, alignment: .leading).padding(12)
        }
    }
}

/// When the last session ended and why; the full record is in the tooltip.
struct LastSessionView: View {
    let result: SessionResult
    let now: Date
    var body: some View {
        HStack(spacing: 4) {
            Icon(.history, size: 13)
            Text("\(SessionText.endedAt(result.end, now: now)) \(result.reason)").monospacedDigit()
        }
        .font(.system(size: 12)).foregroundStyle(AwakeStyle.text3).lineLimit(1)
        // Combine first so the tooltip and the label are attached once, not to every child.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("上次结束 \(SessionText.endedAt(result.end, now: now)) \(result.reason)")
        .help(result.text)
    }
}

/// Large number with small units, e.g. 6 小时 28 分.
struct BigNumber: View {
    let parts: [SessionText.NumberPart]
    var size: CGFloat = 50
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: size * 0.09) {
            ForEach(Array(parts.enumerated()), id: \.offset) { index, part in
                Text(part.value).font(.system(size: size, weight: .light)).monospacedDigit().tracking(-size * 0.02)
                    .foregroundStyle(AwakeStyle.ink)
                Text(part.unit).font(.system(size: max(12, size * 0.28), weight: .medium)).foregroundStyle(AwakeStyle.text2)
                    .padding(.trailing, index < parts.count - 1 ? size * 0.1 : 0)
            }
        }
        .lineLimit(1).minimumScaleFactor(0.6)
    }
}

/// The state at a glance: a status line, one large number with the end time beside it, and a tick meter.
struct StatusHero: View {
    @ObservedObject var model: AppModel
    var compact = false
    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 6 : 8) {
            HStack(spacing: 7) {
                StatusDot(phase: model.phase, blocked: model.isBlocked)
                Text(statusLine).font(.system(size: 12, weight: .semibold)).foregroundStyle(AwakeStyle.text2).lineLimit(1)
                    .layoutPriority(2)
                if model.phase == .off, let last = model.lastSession {
                    LastSessionView(result: last, now: model.now).padding(.leading, 4)
                }
                Spacer(minLength: 6)
                if let badge { ModeBadge(kind: badge).layoutPriority(3) }
            }
            .frame(height: 22)
            if showsTitle {
                title
            } else {
                HStack(alignment: .lastTextBaseline, spacing: 8) {
                    number
                    Spacer(minLength: 4)
                    trailing
                }
                // Empty before a start; it fills when the session begins and drains as time runs out.
                TickMeter(progress: model.active ? model.sessionProgress : 0, unlimited: model.active && model.unlimitedSession, height: compact ? 14 : 16)
            }
        }
    }

    private var statusLine: String { model.active ? "\(model.phaseText) · \(model.sceneDisplayName)" : model.phaseText }
    private var showsTitle: Bool { model.phase == .recovery || model.phase == .confirming || model.isBlocked }
    private var numberSize: CGFloat { compact ? 40 : 50 }

    /// Lid state is the one thing to make obvious, before a start as well as during a session.
    private var badge: ModeBadge.Kind? {
        switch model.phase {
        case .recovery, .confirming: return nil
        case .on: return model.leaseIDActive ? .mayClose : .keepOpen
        case .off: return !model.lidMode ? .keepOpen : model.helperBuildEnabled && model.helperConnected ? .mayClose : .notReady
        }
    }

    /// Recovery, confirmation and whatever blocks a start replace the number.
    private var title: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(model.statusTitle).font(.system(size: compact ? 18 : 20, weight: .semibold))
                .foregroundStyle(model.phase == .recovery ? AwakeStyle.danger : AwakeStyle.warning)
                .lineLimit(2).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
            if model.phase == .recovery, !model.statusDetail.isEmpty {
                Text(model.statusDetail).font(.system(size: 12)).foregroundStyle(AwakeStyle.text2).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, minHeight: compact ? 60 : 76, alignment: .leading)
    }

    @ViewBuilder private var number: some View {
        if model.active && model.unlimitedSession {
            // Only the view ticks; the model publishes nothing for an unchanged unlimited session.
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                let elapsed = model.elapsedSeconds ?? 0
                BigNumber(parts: SessionText.parts(elapsed), size: numberSize).accessibilityElement(children: .ignore)
                    .accessibilityLabel("已运行 \(SessionText.duration(elapsed))")
            }
        } else if model.active {
            BigNumber(parts: SessionText.parts(model.remaining), size: numberSize).accessibilityElement(children: .ignore)
                .accessibilityLabel("剩余 \(SessionText.duration(model.remaining))")
        } else if let planned = model.plannedSeconds {
            BigNumber(parts: SessionText.parts(planned, seconds: false), size: numberSize).accessibilityElement(children: .ignore)
                .accessibilityLabel("时长 \(SessionText.duration(planned))")
        } else {
            Text("不限时").font(.system(size: numberSize * 0.72, weight: .light)).foregroundStyle(AwakeStyle.ink)
        }
    }

    /// Right of the number: when it ends, or that it has no end.
    @ViewBuilder private var trailing: some View {
        if model.active, model.unlimitedSession {
            sideBlock(caption: "已运行", value: "不限时")
        } else if model.active, let startedAt = model.startedAt {
            sideBlock(caption: "结束", value: Self.endClock(startedAt.addingTimeInterval(model.sessionSeconds), now: model.now))
        } else if let planned = model.plannedSeconds {
            // The preview follows the clock without the model publishing while idle.
            TimelineView(.everyMinute) { _ in
                let now = model.now
                sideBlock(caption: "至", value: Self.endClock(now.addingTimeInterval(planned), now: now))
            }
        }
    }
    private func sideBlock(caption: String, value: String) -> some View {
        VStack(alignment: .trailing, spacing: 1) {
            Text(caption).font(.system(size: 11)).foregroundStyle(AwakeStyle.text3)
            Text(value).font(.system(size: compact ? 13 : 15, weight: .semibold)).monospacedDigit().foregroundStyle(AwakeStyle.ink)
        }
        .lineLimit(1).fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(caption == "至" ? "预计 \(value) 结束" : caption == "结束" ? "\(value) 结束" : "\(caption)，\(value)")
    }
    /// "明天 07:10": the end time without the trailing verb, which the caption already carries.
    static func endClock(_ end: Date, now: Date) -> String {
        let text = SessionText.endTime(end, now: now)
        return text.hasSuffix(" 结束") ? String(text.dropLast(3)) : text
    }
}

/// Icon, title, then whatever the row controls or reports.
struct OptionRow<Trailing: View>: View {
    let glyph: Glyph
    let title: String
    var dimmed = false
    var height: CGFloat = 44
    @ViewBuilder var trailing: () -> Trailing
    var body: some View {
        HStack(spacing: 8) {
            Icon(glyph).foregroundStyle(dimmed ? AwakeStyle.text3 : AwakeStyle.text2)
            Text(title).font(.system(size: 13)).foregroundStyle(dimmed ? AwakeStyle.text3 : AwakeStyle.ink).lineLimit(1).fixedSize()
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.horizontal, 12).frame(height: height)
    }
}

/// A switch row for the settings page, with an optional one-line note under the title.
struct ToggleRow: View {
    let title: String
    var detail: String? = nil
    @Binding var isOn: Bool
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13)).foregroundStyle(AwakeStyle.ink)
                if let detail {
                    Text(detail).font(.system(size: 11)).foregroundStyle(AwakeStyle.text3).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            Toggle(title, isOn: $isOn).labelsHidden().toggleStyle(AwakeSwitchStyle())
        }
        .padding(.horizontal, 12).padding(.vertical, 9).frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }
}

struct SectionTitle: View {
    let text: String
    var body: some View {
        Text(text).font(.system(size: 11, weight: .semibold)).foregroundStyle(AwakeStyle.text3).padding(.leading, 4)
    }
}
