import SwiftUI
import AppKit
import AwakeCore

/// Compact status panel shown from the menu bar icon: what is running, until when, under which conditions,
/// plus the few actions needed without the window. Options live in the control window.
struct MenuBarPanel: View {
    @ObservedObject var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 2) {
                Text("KeepMyMacAwake").font(.system(size: 13, weight: .semibold)).padding(.leading, 4)
                Spacer()
                IconButton(glyph: .window, label: "打开控制窗口") { open(.control) }
                // Settings and quit sit one step away so neither is hit by accident.
                Menu {
                    Button("设置…") { open(.settings) }
                    Divider()
                    Button("退出 KeepMyMacAwake") { Task { await model.quit() } }.disabled(model.busy)
                } label: {
                    Color.clear.frame(width: 28, height: 28).contentShape(Rectangle())
                }
                .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
                // A menu dims its own label, so the glyph is drawn on top in the same colour as its neighbour.
                .overlay(Icon(.more, size: 17).foregroundStyle(AwakeStyle.text2).allowsHitTesting(false))
                .help("更多：设置、退出").accessibilityLabel("更多")
            }
            .frame(height: 28)
            StatusHero(model: model, compact: true).padding(.horizontal, 14).padding(.vertical, 13)
                .awakeHero(radius: 14, danger: model.phase == .recovery)
            if !model.hasSession && !model.needsRecovery {
                SceneStrip(model: model, compact: true)
            }
            FactGrid(rows: rows, cellHeight: 54, valueSize: 13, warnings: warnings)
            PrimaryActions(model: model, compact: true)
        }
        .padding(12)
        .frame(width: 320)
        .foregroundStyle(AwakeStyle.ink)
        .background(AwakeStyle.page)
        .tint(AwakeStyle.brandLine)
    }

    /// Session facts while running, then the readings the stop rules watch. Unknown values stay "未知".
    private var rows: [[(String, String)]] {
        var rows: [[(String, String)]] = []
        if model.active {
            var session = [("开始", model.startTimeText ?? "—")]
            if !model.unlimitedSession, let elapsed = model.elapsedSeconds { session.append(("已运行", SessionText.duration(elapsed))) }
            session.append(("屏幕", SessionText.screenMode(model.screenMode)))
            rows.append(session)
        }
        rows.append([("电源", model.powerText), ("网络", model.networkText), ("散热", model.thermalDescription)])
        if model.lidMode { rows.append([("后台组件", model.helperState)]) }
        return rows
    }
    private var warnings: Set<String> {
        var names: Set<String> = []
        if model.powerWarning { names.insert("电源") }
        if model.networkWarning { names.insert("网络") }
        if model.thermalWarning { names.insert("散热") }
        if model.lidMode && !model.helperConnected { names.insert("后台组件") }
        return names
    }

    private func open(_ tab: PanelTab) {
        // Close the menu bar panel first so the control window can take focus.
        if let panel = NSApp.keyWindow, panel !== ControlWindow.shared.window { panel.close() }
        ControlWindow.shared.show(tab: tab)
    }
}

/// Menu bar icon and optional countdown. Shape, not just color, signals state: an empty cup, a full cup with
/// steam, or a cup with an exclamation mark.
struct MenuBarLabel: View {
    @ObservedObject var model: AppModel
    var body: some View {
        HStack(spacing: 3) {
            Image(nsImage: image)
            if model.active && model.showCountdown {
                Text(model.unlimitedSession ? "∞" : SessionText.menuBar(remaining: model.remaining)).monospacedDigit()
            }
        }
        .accessibilityLabel(accessibility)
    }
    private var image: NSImage {
        switch model.phase {
        case .on: return MenuBarIcon.on
        case .off: return MenuBarIcon.off
        case .confirming, .recovery: return MenuBarIcon.alert
        }
    }
    private var accessibility: String {
        if model.active && !model.unlimitedSession {
            return "KeepMyMacAwake 保持唤醒中，剩余 \(SessionText.duration(model.remaining))"
        }
        return "KeepMyMacAwake \(model.phaseText)"
    }
}
