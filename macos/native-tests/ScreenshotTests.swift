import XCTest
import SwiftUI
import AppKit
import AwakeCore
import AwakeShared
@testable import AwakeApp

/// Renders README/review screenshots offscreen with injected state.
/// Run: AWAKE_SCREENSHOTS=/path/to/dir swift test --filter ScreenshotTests
final class ScreenshotTests: XCTestCase {
    private let sample = PowerSample(onAC: true, batteryPercent: 86, thermal: .nominal, networkAvailable: true)
    private var calendarStart: Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 10, day: 14, hour: 23, minute: 10))!
    }

    @MainActor func testRenderScreenshots() async throws {
        guard let path = ProcessInfo.processInfo.environment["AWAKE_SCREENSHOTS"] else {
            throw XCTSkip("Set AWAKE_SCREENSHOTS to render screenshots")
        }
        let output = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let suite = "io.github.diguike.KeepMyMacAwake.screenshots.\(UUID())"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let previous = SessionResult(start: calendarStart.addingTimeInterval(-86400), end: calendarStart.addingTimeInterval(-86400 + 8 * 3600),
                                     reason: StopReason.expired.message)
        defaults.set(try JSONEncoder().encode(previous), forKey: "lastResult.v1")
        var time: Double = 0
        let sample = self.sample
        let base = calendarStart
        let model = AppModel(defaults: defaults, sample: { sample },
                             clock: { ClockSample(wall: base.addingTimeInterval(time), continuous: time) },
                             helperStatus: { .notRegistered }, startMonitoring: false)
        await model.refresh()

        model.acknowledge()
        model.chooseScene("夜间")
        for appearance in ["light", "dark"] {
            try render(controlPage(model, dark: appearance == "dark"), "control-idle-\(appearance)", output, dark: appearance == "dark")
            try render(popover(MenuBarPanel(model: model)), "menubar-idle-\(appearance)", output, dark: appearance == "dark")
            try render(menuBarItem(model), "menubar-label-idle-\(appearance)", output, dark: appearance == "dark")
        }
        PanelRouter.shared.tab = .settings
        for appearance in ["light", "dark"] {
            try render(controlPage(model, dark: appearance == "dark"), "settings-\(appearance)", output, dark: appearance == "dark")
        }
        PanelRouter.shared.tab = .control
        // Adjusted scene: custom minutes in the duration row, battery limit row, "已调整" on the tile.
        model.durationMinutes = 0; model.requireAC = false
        try render(controlPage(model, dark: false), "control-adjusted-light", output)
        // Lid scene without a connected helper: the warning state of the status card.
        model.chooseScene("有网时")
        for appearance in ["light", "dark"] {
            try render(controlPage(model, dark: appearance == "dark"), "control-blocked-\(appearance)", output, dark: appearance == "dark")
        }

        // Start an ordinary session, then show it as the night scene without creating real dimming overlays.
        model.chooseScene("日常"); model.durationMinutes = 480
        await model.start()
        XCTAssertTrue(model.active, model.message)
        model.scene = "夜间"; model.screenMode = "夜间柔光"
        time = 92 * 60; await model.refresh()
        for appearance in ["light", "dark"] {
            try render(controlPage(model, dark: appearance == "dark"), "control-active-\(appearance)", output, dark: appearance == "dark")
            try render(popover(MenuBarPanel(model: model)), "menubar-active-\(appearance)", output, dark: appearance == "dark")
            try render(menuBarItem(model), "menubar-label-active-\(appearance)", output, dark: appearance == "dark")
        }
        let stopped = await model.stop()
        XCTAssertTrue(stopped, model.message)
    }

    /// Closed-lid states need a helper: a connected one before and during an unlimited session, then one that
    /// reports sleep settings were not restored. The network reading is unknown throughout.
    @MainActor func testRenderLidScreenshots() async throws {
        guard let path = ProcessInfo.processInfo.environment["AWAKE_SCREENSHOTS"] else {
            throw XCTSkip("Set AWAKE_SCREENSHOTS to render screenshots")
        }
        let output = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let sample = PowerSample(onAC: true, batteryPercent: 100, thermal: .fair, networkAvailable: nil)
        let id = UUID()
        var time: Double = 0
        var phase = SessionPhase.off
        let base = Calendar.current.date(from: DateComponents(year: 2026, month: 10, day: 14, hour: 22, minute: 5))!
        let model = AppModel(defaults: nil, sample: { sample },
                             clock: { ClockSample(wall: base.addingTimeInterval(time), continuous: time) },
                             helperStatus: { .enabled }, helperRequest: { request in
            if request.operation == .acquire { phase = .active }
            let failure = phase == .recoveryRequired ? "无法确认 SleepDisabled 已还原" : nil
            return HelperReply(status: SessionStatus(phase: phase, leaseID: phase == .active ? id : nil, error: failure), sample: sample)
        }, startMonitoring: false)
        await model.refresh()
        XCTAssertTrue(model.helperConnected)
        model.acknowledge()
        model.chooseScene("接电合盖")
        for appearance in ["light", "dark"] {
            try render(controlPage(model, dark: appearance == "dark"), "control-lid-idle-\(appearance)", output, dark: appearance == "dark")
        }
        try render(popover(MenuBarPanel(model: model)), "menubar-lid-idle-light", output)
        await model.start()
        XCTAssertTrue(model.active, model.message)
        time = 92 * 60; await model.refresh()
        for appearance in ["light", "dark"] {
            try render(controlPage(model, dark: appearance == "dark"), "control-lid-active-\(appearance)", output, dark: appearance == "dark")
            try render(popover(MenuBarPanel(model: model)), "menubar-lid-active-\(appearance)", output, dark: appearance == "dark")
        }
        phase = .recoveryRequired
        time += 10; await model.refresh()
        XCTAssertTrue(model.needsRecovery)
        for appearance in ["light", "dark"] {
            try render(controlPage(model, dark: appearance == "dark"), "control-recovery-\(appearance)", output, dark: appearance == "dark")
        }
        try render(popover(MenuBarPanel(model: model)), "menubar-recovery-light", output)
        for appearance in ["light", "dark"] {
            try render(menuBarItem(model), "menubar-label-alert-\(appearance)", output, dark: appearance == "dark")
        }
    }

    /// The control page at the height its window fits to, measured the same way ControlWindow measures it.
    @MainActor private func controlPage(_ model: AppModel, dark: Bool) -> some View {
        let sizer = ControlWindow()
        let probe = NSHostingView(rootView: ControlPanel(model: model, sizing: sizer).frame(height: 1400)
            .environment(\.colorScheme, dark ? .dark : .light))
        probe.frame = NSRect(x: 0, y: 0, width: 460, height: 1400)
        let window = NSWindow(contentRect: probe.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = probe
        probe.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        window.orderOut(nil)
        let height = sizer.pageHeight - ControlWindow.topInset
        return ControlPanel(model: model).frame(height: height > 100 ? height : 760)
    }

    /// The status item as it sits in the menu bar: template cup and optional countdown.
    private func menuBarItem(_ model: AppModel) -> some View {
        MenuBarLabel(model: model).font(.system(size: 13)).padding(.horizontal, 8).frame(height: 24)
            .background(Color(nsColor: .windowBackgroundColor))
    }

    private func popover<V: View>(_ view: V) -> some View {
        view.background(Color(nsColor: .windowBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .padding(1).background(Color.primary.opacity(0.12), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    @MainActor private func render<V: View>(_ view: V, _ name: String, _ output: URL, dark: Bool = false) throws {
        let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let host = NSHostingView(rootView: view.environment(\.colorScheme, dark ? .dark : .light))
        host.appearance = appearance
        let size = host.fittingSize
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.appearance = appearance
        window.isOpaque = false; window.backgroundColor = .clear
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        // cacheDisplay draws SwiftUI shadows on the wrong side, so render the layer tree instead. It comes out
        // upside down, and shadow offsets ignore the CTM, so flip the finished bitmap rather than the context.
        let layer = try XCTUnwrap(host.layer)
        let width = Int(size.width * 2), height = Int(size.height * 2)
        func bitmap() throws -> CGContext {
            try XCTUnwrap(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                    space: CGColorSpace(name: CGColorSpace.displayP3)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        }
        let upsideDown = try bitmap()
        upsideDown.scaleBy(x: 2, y: 2)
        appearance?.performAsCurrentDrawingAppearance { layer.render(in: upsideDown) }
        let upright = try bitmap()
        upright.translateBy(x: 0, y: CGFloat(height)); upright.scaleBy(x: 1, y: -1)
        upright.draw(try XCTUnwrap(upsideDown.makeImage()), in: CGRect(x: 0, y: 0, width: width, height: height))
        let rep = NSBitmapImageRep(cgImage: try XCTUnwrap(upright.makeImage()))
        let data = try XCTUnwrap(rep.representation(using: .png, properties: [:]))
        try data.write(to: output.appendingPathComponent("\(name).png"))
        window.orderOut(nil)
    }
}
