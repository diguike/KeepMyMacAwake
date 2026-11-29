import XCTest
import AppKit
import AwakeCore
@testable import AwakeApp

/// The control window hugs its page. On 2026-11-29 a v0.5.0 window kept resizing itself inside one layout pass
/// after the display slept, pinning a core and growing memory by about 1.6 GB in 80 seconds.
final class ControlWindowTests: XCTestCase {
    private let screen = NSRect(x: 0, y: 0, width: 1512, height: 944)

    func testFittedFrameKeepsTopEdgeAndStaysOnScreen() throws {
        let current = NSRect(x: 100, y: 200, width: 460, height: 600)
        let taller = try XCTUnwrap(ControlWindow.fittedFrame(current, height: 700, visible: screen))
        XCTAssertEqual(taller.maxY, current.maxY)
        XCTAssertEqual(taller.height, 700)
        XCTAssertEqual(taller.width, 460)
        let huge = try XCTUnwrap(ControlWindow.fittedFrame(current, height: 5000, visible: screen))
        XCTAssertEqual(huge.height, screen.height - 20)
        XCTAssertGreaterThanOrEqual(huge.minY, screen.minY)
        XCTAssertEqual(ControlWindow.fittedFrame(current, height: 120, visible: screen)?.height, 400)
    }

    func testFittedFrameIsStableOnceApplied() throws {
        let current = NSRect(x: 100, y: 200, width: 460, height: 600)
        let fitted = try XCTUnwrap(ControlWindow.fittedFrame(current, height: 731.5, visible: screen))
        XCTAssertNil(ControlWindow.fittedFrame(fitted, height: 731.5, visible: screen))
        XCTAssertNil(ControlWindow.fittedFrame(current, height: 600.5, visible: screen))
    }

    func testFittedFrameLeavesWindowAloneWithoutUsableScreen() {
        let current = NSRect(x: 100, y: 200, width: 460, height: 600)
        XCTAssertNil(ControlWindow.fittedFrame(current, height: 700, visible: .zero))
        XCTAssertNil(ControlWindow.fittedFrame(current, height: 700, visible: NSRect(x: 0, y: 0, width: 460, height: 300)))
        XCTAssertNil(ControlWindow.fittedFrame(current, height: .infinity, visible: screen))
        XCTAssertNil(ControlWindow.fittedFrame(current, height: .nan, visible: screen))
        XCTAssertNil(ControlWindow.fittedFrame(current, height: 0, visible: screen))
    }

    @MainActor func testWindowShowsWholePageBelowTitleBar() throws {
        let (control, window) = try showControlWindow()
        defer { window.orderOut(nil) }
        let visible = try XCTUnwrap(window.screen ?? NSScreen.main).visibleFrame
        try XCTSkipIf(control.pageHeight + 60 > visible.height, "Display too short to show the whole page")
        XCTAssertEqual(window.contentLayoutRect.height, control.pageHeight, accuracy: 1, "No clipped bottom, no empty area")
        control.model?.requireAC = false
        settle()
        XCTAssertEqual(window.contentLayoutRect.height, control.pageHeight, accuracy: 1)
        PanelRouter.shared.tab = .settings
        settle()
        XCTAssertEqual(window.contentLayoutRect.height, control.pageHeight, accuracy: 1, "Settings has no pinned actions")
        PanelRouter.shared.tab = .control
        settle()
        XCTAssertEqual(window.contentLayoutRect.height, control.pageHeight, accuracy: 1)
    }

    @MainActor func testResizingWindowDoesNotTriggerAnotherResize() throws {
        let (control, window) = try showControlWindow()
        defer { window.orderOut(nil) }
        let resizes = ResizeCounter(window)
        var frame = window.frame
        frame.size.height -= 120; frame.origin.y += 120
        window.setFrame(frame, display: true)
        settle()
        XCTAssertEqual(resizes.count, 1, "Only the external resize; the page must not answer it with another")
        XCTAssertEqual(window.frame.height, frame.height)
        withExtendedLifetime(control) {}
    }

    @MainActor func testContentChangeResizesOnceAndSettles() throws {
        let (control, window) = try showControlWindow()
        defer { window.orderOut(nil) }
        let visible = try XCTUnwrap(window.screen ?? NSScreen.main).visibleFrame
        // On a short display the window already sits at its height limit and cannot grow.
        try XCTSkipIf(window.frame.height >= visible.height - 21, "Display too short for the window to grow")
        let before = window.frame.height
        let resizes = ResizeCounter(window)
        // Turning off "仅在接通电源时运行" adds the battery limit row.
        control.model?.requireAC = false
        settle()
        XCTAssertEqual(resizes.count, 1)
        XCTAssertGreaterThan(window.frame.height, before)
        let fitted = window.frame.height
        settle()
        XCTAssertEqual(resizes.count, 1, "The fitted window must stay put")
        XCTAssertEqual(window.frame.height, fitted)
    }

    @MainActor func testBurstOfMeasurementsResizesOnceOutsideTheCallingPass() throws {
        let (control, window) = try showControlWindow()
        defer { window.orderOut(nil) }
        let resizes = ResizeCounter(window)
        // End well below the page's real content so the window shrinks on any display, including one where it
        // already sits at its height limit.
        for height in stride(from: 300, through: 100, by: -2) { control.fit(content: CGFloat(height)) }
        XCTAssertEqual(resizes.count, 0, "Measurements must not resize the window synchronously")
        settle()
        // One resize for the whole burst; the real page may then measure itself once more and fit back.
        XCTAssertGreaterThanOrEqual(resizes.count, 1)
        XCTAssertLessThanOrEqual(resizes.count, 2)
        let settled = resizes.count
        settle()
        XCTAssertEqual(resizes.count, settled, "The window must come to rest")
    }

    @MainActor private func showControlWindow() throws -> (ControlWindow, NSWindow) {
        guard !NSScreen.screens.isEmpty else { throw XCTSkip("No display attached to test host") }
        _ = NSApplication.shared
        PanelRouter.shared.tab = .control
        let sample = PowerSample(onAC: true, batteryPercent: 80, thermal: .nominal, networkAvailable: true)
        let model = AppModel(defaults: nil, sample: { sample }, helperStatus: { .notRegistered }, startMonitoring: false)
        model.onboarded = true
        let control = ControlWindow()
        control.model = model
        control.show()
        let window = try XCTUnwrap(control.window)
        settle()
        return (control, window)
    }

    @MainActor private func settle() { RunLoop.main.run(until: Date().addingTimeInterval(0.6)) }
}

private final class ResizeCounter {
    private(set) var count = 0
    private var observer: NSObjectProtocol?
    init(_ window: NSWindow) {
        observer = NotificationCenter.default.addObserver(forName: NSWindow.didResizeNotification, object: window, queue: nil) { [weak self] _ in
            self?.count += 1
        }
    }
    deinit { observer.map(NotificationCenter.default.removeObserver) }
}
