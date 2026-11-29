import SwiftUI
import AppKit
import CoreServices
import AwakeCore

@main struct KeepMyMacAwakeApp: App {
    @NSApplicationDelegateAdaptor(AwakeAppDelegate.self) private var delegate
    @StateObject private var model = AppModel.shared
    var body: some Scene {
        MenuBarExtra {
            MenuBarPanel(model: model)
        } label: {
            MenuBarLabel(model: model)
        }.menuBarExtraStyle(.window)
    }
}

@MainActor final class AwakeAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        let event = NSAppleEventManager.shared().currentAppleEvent
        let properties = event?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))
        let isLogin = event?.eventID == AEEventID(kAEOpenApplication) && properties?.enumCodeValue == OSType(keyAELaunchedAsLogInItem)
        if !isLogin { ControlWindow.shared.show() }
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        ControlWindow.shared.show(); return true
    }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if !AppModel.shared.hasSession { return .terminateNow }
        Task { let stopped = await AppModel.shared.stop(); sender.reply(toApplicationShouldTerminate: stopped) }
        return .terminateLater
    }
}

@MainActor final class ControlWindow {
    static let shared = ControlWindow()
    /// Space above the page, under the transparent title bar.
    static let topInset: CGFloat = 14
    private(set) var window: NSWindow?
    /// Tests host their own model; the app shows the shared one.
    var model: AppModel?
    private var headerHeight: CGFloat = 0
    private var contentHeight: CGFloat = 0
    private var footerHeight: CGFloat = 0
    private var fitScheduled = false
    func show(tab: PanelTab? = nil) {
        if let tab { PanelRouter.shared.tab = tab }
        if window == nil {
            // Fit the whole control page on most screens; smaller screens scroll.
            let available = NSScreen.main?.visibleFrame.height ?? 800
            let height = max(560, min(900, available - 40))
            let next = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 460, height: height),
                                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
            next.title = "KeepMyMacAwake"
            next.titleVisibility = .hidden
            next.titlebarAppearsTransparent = true
            next.backgroundColor = AwakeStyle.pageNS
            next.isReleasedWhenClosed = false
            window = next
            let host = NSHostingView(rootView: ControlPanel(model: model ?? .shared, sizing: self).padding(.top, Self.topInset))
            host.sizingOptions = []
            next.contentView = host
            next.contentMinSize = NSSize(width: 460, height: 360)
            next.contentMaxSize = NSSize(width: 460, height: 1400)
            next.center()
        }
        window?.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
        // Heights measured while the window was closed have not been applied yet.
        scheduleFit()
    }
    /// Records the measured heights of the title row, the scrolling page and the pinned actions. None of them
    /// depend on the window's own height, so resizing the window never produces a new measurement.
    func fit(header: CGFloat? = nil, content: CGFloat? = nil, footer: CGFloat? = nil) {
        if let header { headerHeight = header }
        if let content { contentHeight = content }
        if let footer { footerHeight = footer }
        scheduleFit()
    }
    /// Measurements arrive inside a layout pass, and resizing there would lay out again before the pass ends.
    /// Resize on a later main-queue turn instead, once for a burst of measurements.
    private func scheduleFit() {
        guard !fitScheduled else { return }
        fitScheduled = true
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated {
                self?.fitScheduled = false
                self?.applyFit()
            }
        }
    }
    private func applyFit() {
        // A closed window is fitted when it is shown again. With no display (lid closed, displays asleep or
        // being reconfigured) there is nothing to fit to, so leave the window as it is.
        guard let window, window.isVisible, headerHeight > 0, contentHeight > 0,
              let screen = window.screen ?? NSScreen.main else { return }
        // SwiftUI lays the page out below the transparent title bar, which depends only on the window style.
        let titleBar = window.frame.height - window.contentLayoutRect.height
        guard let frame = Self.fittedFrame(window.frame, height: pageHeight + titleBar, visible: screen.visibleFrame) else { return }
        window.setFrame(frame, display: true)
    }
    /// Height of the whole page below the title bar.
    var pageHeight: CGFloat { Self.topInset + headerHeight + contentHeight + footerHeight }
    /// The frame that is `wanted` points tall, keeping the top edge in place and staying within `visible`;
    /// nil when the window already fits or the visible area is too small to fit to.
    nonisolated static func fittedFrame(_ current: NSRect, height wanted: CGFloat, visible: NSRect) -> NSRect? {
        let limit = visible.height - 20
        guard wanted.isFinite, wanted > 0, limit >= 360 else { return nil }
        let height = min(max(wanted.rounded(.up), 400), limit)
        guard abs(height - current.height) > 1 else { return nil }
        var frame = current
        frame.origin.y += current.height - height
        frame.size.height = height
        if frame.minY < visible.minY { frame.origin.y = visible.minY }
        return frame
    }
}
