import SwiftUI
import AppKit
import AwakeCore

enum PanelTab: String { case control = "控制", settings = "设置" }

/// Lets the menu bar panel open the control window on a specific page.
@MainActor final class PanelRouter: ObservableObject {
    static let shared = PanelRouter()
    @Published var tab: PanelTab = .control
}

/// Reports its height when it appears and whenever it changes.
private struct HeightReporter: View {
    let report: (CGFloat) -> Void
    var body: some View {
        GeometryReader { geometry in
            Color.clear
                .onAppear { report(geometry.size.height) }
                .onChange(of: geometry.size.height) { _, height in report(height) }
        }
    }
}

struct ControlPanel: View {
    @ObservedObject var model: AppModel
    @ObservedObject var router: PanelRouter = .shared
    /// The window that hugs this page; nil when the page is rendered on its own.
    weak var sizing: ControlWindow?

    var body: some View {
        // The window hugs the page instead of leaving an empty area below it. Only parts whose height does not
        // follow the window's are measured, so a resize cannot trigger another one.
        VStack(spacing: 0) {
            // Pinned: the title row and, on the control page, the status card.
            VStack(spacing: 12) {
                HStack(spacing: 9) {
                    AppMark(size: 26)
                    Text(router.tab == .settings ? "设置" : "KeepMyMacAwake").font(.system(size: 14, weight: .semibold))
                    Spacer()
                    if router.tab == .settings {
                        Button("完成") { router.tab = .control }
                            .buttonStyle(AwakeButtonStyle(kind: .secondary, size: .small))
                            .keyboardShortcut(.cancelAction).help("返回控制页")
                    } else {
                        IconButton(glyph: .settings, label: "设置") { router.tab = .settings }
                    }
                }
                .frame(height: 28)
                if router.tab == .control {
                    StatusHero(model: model).padding(.horizontal, 18).padding(.vertical, 16)
                        .awakeHero(danger: model.phase == .recovery)
                }
            }
            .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 4)
            .background(HeightReporter { sizing?.fit(header: $0) })
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if router.tab == .settings { SettingsView(model: model) } else { controls }
                }
                // Insets leave room for the cards' shadows inside the scroll clip.
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 16)
                .background(HeightReporter { sizing?.fit(content: $0) })
            }
            .scrollIndicators(.hidden)
            if router.tab == .control {
                VStack(spacing: 0) {
                    Rectangle().fill(AwakeStyle.divider).frame(height: 0.5)
                    PrimaryActions(model: model).padding(.horizontal, 16).padding(.vertical, 12)
                }
                .background(HeightReporter { sizing?.fit(footer: $0) })
                .onDisappear { sizing?.fit(footer: 0) }
            }
        }
        .frame(width: 460).frame(minHeight: 300, idealHeight: 760, maxHeight: .infinity)
        .foregroundStyle(AwakeStyle.ink)
        .background(AwakeStyle.page)
        .tint(AwakeStyle.brandLine)
    }

    @ViewBuilder private var controls: some View {
        if model.hasSession {
            SessionSummary(model: model)
        } else {
            SceneStrip(model: model)
            OptionsCard(model: model)
            StopRulesCard(model: model)
        }
    }
}

/// The four scenes in one row. A scene is a preset: the two cards below show what it sets.
struct SceneStrip: View {
    @ObservedObject var model: AppModel
    var compact = false
    var body: some View {
        HStack(spacing: compact ? 6 : 8) {
            ForEach(AwakeStyle.scenes, id: \.name) { scene in
                let selected = model.scene == scene.name
                SceneTile(name: scene.name, glyph: selected ? scene.selected : scene.glyph, selected: selected,
                          customized: selected && model.preferences.isCustomized, compact: compact) { model.chooseScene(scene.name) }
            }
        }
        .disabled(model.busy)
    }
}

struct SceneTile: View {
    let name: String
    let glyph: Glyph
    let selected: Bool
    var customized = false
    var compact = false
    let action: () -> Void
    @State private var hovering = false
    private var preset: ScenePreset? { ScenePreset.named(name) }
    private var title: String { preset?.displayName ?? name }
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 0) {
                    Icon(glyph, size: compact ? 18 : 20).foregroundStyle(selected ? AwakeStyle.brandLine : hovering ? AwakeStyle.ink : AwakeStyle.text2)
                    Spacer(minLength: 0)
                    if customized {
                        Text("已调整").font(.system(size: 10.5, weight: .semibold)).foregroundStyle(AwakeStyle.warning).fixedSize()
                    }
                }
                Spacer(minLength: 0)
                Text(title).font(.system(size: compact ? 12 : 13, weight: selected ? .semibold : .medium)).foregroundStyle(AwakeStyle.ink)
                    .lineLimit(1).minimumScaleFactor(0.85)
            }
            .padding(.horizontal, compact ? 8 : 10).padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading).frame(height: compact ? 56 : 60)
            .background {
                shape.fill(AwakeStyle.card)
                    .shadow(color: selected ? AwakeStyle.brand.opacity(0.16) : AwakeStyle.shadowContact, radius: selected ? 4 : 0.75, y: selected ? 3 : 1)
                    .shadow(color: AwakeStyle.shadowKey, radius: hovering && !selected ? 7 : 4, y: hovering && !selected ? 5 : 3)
            }
            .overlay { if selected { shape.inset(by: -3).strokeBorder(AwakeStyle.brandHalo, lineWidth: 3) } }
            .overlay(shape.strokeBorder(selected ? AwakeStyle.brandLine : AwakeStyle.cardEdge, lineWidth: selected ? 1.5 : 0.5))
            .contentShape(shape)
        }
        .buttonStyle(ScaleOnPress())
        .onHover { hovering = $0 }
        .accessibilityLabel(customized ? "\(title)，已调整" : title).accessibilityAddTraits(selected ? .isSelected : [])
        .help(customized ? "\(preset?.preferences.summary ?? title)。已调整，再点一次恢复预设" : preset?.preferences.summary ?? title)
    }
}

private struct ScaleOnPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.98 : 1).animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

/// How to keep awake: duration, screen and lid.
struct OptionsCard: View {
    @ObservedObject var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 8) {
                    Icon(.hourglass).foregroundStyle(AwakeStyle.text2)
                    Text("时长").font(.system(size: 13))
                    Spacer(minLength: 8)
                    if model.durationMinutes == 0 {
                        TextField("1–1440", value: $model.customMinutes, format: .number)
                            .textFieldStyle(.roundedBorder).controlSize(.small).multilineTextAlignment(.trailing).frame(width: 64)
                            .accessibilityLabel("自定义分钟")
                        Text("分钟").font(.system(size: 12)).foregroundStyle(AwakeStyle.text2)
                    }
                }
                .frame(height: 20)
                PillPicker(options: [(30, "30 分钟"), (60, "1 小时"), (120, "2 小时"), (480, "8 小时"), (-1, "不限时"), (0, "自定义")],
                           selection: $model.durationMinutes, fill: true)
                    .accessibilityElement(children: .contain).accessibilityLabel("时长")
            }
            .padding(.horizontal, 12).padding(.top, 10).padding(.bottom, 12)
            .help("到点自动结束，Mac 恢复正常睡眠。自定义 1–1440 分钟")
            RowDivider()
            OptionRow(glyph: .screen, title: "屏幕") {
                if model.nightMode {
                    Slider(value: $model.dimAmount, in: 0.8...0.98).controlSize(.small).frame(width: 78).accessibilityLabel("调暗程度")
                    Text("\(Int((model.dimAmount * 100).rounded()))%").font(.system(size: 12)).monospacedDigit()
                        .foregroundStyle(AwakeStyle.text2).frame(width: 30, alignment: .trailing)
                }
                PillPicker(options: ["自动熄屏", "保持常亮", "夜间柔光"].map { ($0, SessionText.screenMode($0)) },
                           selection: $model.screenMode, segmentWidth: 56)
                    .accessibilityElement(children: .contain).accessibilityLabel("屏幕")
            }
            .help(SessionText.screenModeHelp)
            RowDivider()
            OptionRow(glyph: .lidClosed, title: "合盖运行") {
                if model.lidMode {
                    if model.helperConnected {
                        HStack(spacing: 3) { Icon(.check, size: 13); Text("后台组件\(model.helperState)").font(.system(size: 12)) }
                            .foregroundStyle(AwakeStyle.text2)
                    } else {
                        Reading(text: "后台组件\(model.helperState)", warning: true)
                    }
                }
                Toggle("合盖运行", isOn: $model.lidMode).labelsHidden().toggleStyle(AwakeSwitchStyle())
            }
            .accessibilityElement(children: .combine)
            .help("合盖后继续运行。关闭时，合盖会正常睡眠")
            if model.lidMode && !model.helperConnected {
                AuthorizationCard(model: model).padding(.horizontal, 12).padding(.bottom, 12)
            }
        }
        .awakeCard()
        .disabled(model.busy)
    }
}

/// When it stops on its own: each rule sits next to the live reading it watches.
struct StopRulesCard: View {
    @ObservedObject var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            OptionRow(glyph: model.sample.onAC == false ? .battery : .bolt, title: "仅接电") {
                Reading(text: model.powerText, warning: model.powerWarning)
                Toggle("仅接电", isOn: $model.requireAC).labelsHidden().toggleStyle(AwakeSwitchStyle())
            }
            .accessibilityElement(children: .combine)
            .help("只在接通电源时运行，拔掉电源即停止。关闭后可用电池，电量降到下限时停止")
            if !model.requireAC {
                HStack(spacing: 8) {
                    Text("电量下限").font(.system(size: 13))
                    Spacer()
                    Text("\(model.minimumBattery)%").font(.system(size: 13)).monospacedDigit().foregroundStyle(AwakeStyle.text2)
                    Stepper("电量下限", value: $model.minimumBattery, in: 10...80, step: 5).labelsHidden()
                }
                .padding(.leading, 36).padding(.trailing, 12).frame(height: 36).padding(.bottom, 4)
                .help("电量降到这个值时停止")
            }
            RowDivider()
            OptionRow(glyph: .wifi, title: "断网即停") {
                Reading(text: model.networkText, warning: model.networkWarning).help(AppModel.networkHelp)
                Toggle("断网即停", isOn: $model.requireNetwork).labelsHidden().toggleStyle(AwakeSwitchStyle())
            }
            .accessibilityElement(children: .combine)
            .help("只检测系统是否有可用网络；网络恢复后不会自动开始")
            RowDivider()
            OptionRow(glyph: .thermo, title: "散热保护") {
                Reading(text: model.thermalDescription, warning: model.thermalWarning)
                Icon(.lock, size: 15).foregroundStyle(AwakeStyle.text3).frame(width: 38, alignment: .trailing)
                    .help("始终开启，不能关闭")
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("散热保护，始终开启，当前\(model.thermalDescription)")
            .help(AppModel.thermalHelp)
        }
        .awakeCard()
        .disabled(model.busy)
    }
}

/// Read-only facts and rules of the running session, in place of disabled controls.
struct SessionSummary: View {
    @ObservedObject var model: AppModel
    var body: some View {
        FactGrid(rows: [facts])
        VStack(spacing: 0) {
            OptionRow(glyph: .screen, title: "屏幕", height: 40) {
                Text(SessionText.screenMode(model.screenMode) + (model.nightMode ? " \(Int((model.dimAmount * 100).rounded()))%" : ""))
                    .font(.system(size: 13)).monospacedDigit()
            }
            .help(SessionText.screenModeHelp)
            RowDivider()
            OptionRow(glyph: .lidClosed, title: "合盖运行", height: 40) {
                Text(model.lidMode ? "开" : "关").font(.system(size: 13))
            }
            .help(model.lidMode ? "可以合盖。请放在通风处，不要放进包里" : "当前没有开启合盖，合盖后会正常睡眠")
            if model.lidMode {
                RowDivider()
                OptionRow(glyph: .helper, title: "后台组件", height: 40) {
                    Reading(text: model.helperState, warning: !model.helperConnected)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .awakeCard()
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Text("停止条件").font(.system(size: 12, weight: .semibold))
                Spacer()
                InfoButton(text: "任一条件发生就停止，并恢复正常睡眠。读不到电源、网络或散热状态时也会停止。", label: "停止条件说明")
            }
            .padding(.leading, 12).padding(.trailing, 6).frame(height: 36)
            RowDivider()
            OptionRow(glyph: .hourglass, title: "时间到", dimmed: model.unlimitedSession, height: 40) {
                if model.unlimitedSession { Tag(text: "未启用") }
                Text(model.unlimitedSession ? "不限时" : endText).font(.system(size: 13)).monospacedDigit()
                    .foregroundStyle(model.unlimitedSession ? AwakeStyle.text3 : AwakeStyle.ink)
            }
            RowDivider()
            if model.requireAC {
                OptionRow(glyph: model.sample.onAC == false ? .battery : .bolt, title: "仅接电", height: 40) {
                    Reading(text: model.powerText, warning: model.powerWarning)
                }
            } else {
                OptionRow(glyph: .battery, title: "电量下限 \(model.minimumBattery)%", height: 40) {
                    Reading(text: model.powerText, warning: model.powerWarning)
                }
            }
            RowDivider()
            OptionRow(glyph: .thermo, title: "散热保护", height: 40) {
                Reading(text: model.thermalDescription, warning: model.thermalWarning)
            }
            .help(AppModel.thermalHelp)
            RowDivider()
            OptionRow(glyph: .wifi, title: "断网即停", dimmed: !model.requireNetwork, height: 40) {
                if !model.requireNetwork { Tag(text: "未启用") }
                Reading(text: model.networkText, warning: model.networkWarning, dimmed: !model.requireNetwork)
            }
            .help(AppModel.networkHelp)
        }
        .awakeCard()
    }

    private var endText: String {
        guard let startedAt = model.startedAt else { return "" }
        return StatusHero.endClock(startedAt.addingTimeInterval(model.sessionSeconds), now: model.now)
    }
    private var facts: [(String, String)] {
        var cells = [("开始", model.startTimeText ?? "—")]
        if !model.unlimitedSession, let elapsed = model.elapsedSeconds { cells.append(("已运行", SessionText.duration(elapsed))) }
        cells.append(("时长", model.unlimitedSession ? "不限时" : SessionText.duration(model.sessionSeconds)))
        return cells
    }
}

/// Captioned values in equal cells, one or more rows in a single card.
struct FactGrid: View {
    let rows: [[(String, String)]]
    var cellHeight: CGFloat = 60
    var valueSize: CGFloat = 14
    var warnings: Set<String> = []
    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                if index > 0 { Rectangle().fill(AwakeStyle.hairline).frame(height: 1) }
                HStack(spacing: 0) {
                    ForEach(Array(row.enumerated()), id: \.offset) { column, cell in
                        if column > 0 { Rectangle().fill(AwakeStyle.hairline).frame(width: 1) }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(cell.0).font(.system(size: 11)).foregroundStyle(AwakeStyle.text3)
                            let alert = warnings.contains(cell.0) || cell.1.contains("未知")
                            Text(cell.1).font(.system(size: valueSize, weight: .semibold)).monospacedDigit()
                                .foregroundStyle(alert ? AwakeStyle.warning : AwakeStyle.ink).lineLimit(1).minimumScaleFactor(0.8)
                        }
                        .padding(.horizontal, 12).frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityElement(children: .combine)
                    }
                }
                .frame(height: cellHeight)
            }
        }
        .awakeCard()
    }
}

/// Start/stop stays pinned below the scrolling controls; the line below shows errors only.
struct PrimaryActions: View {
    @ObservedObject var model: AppModel
    var compact = false
    private var size: AwakeButtonStyle.Size { compact ? .compact : .regular }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if model.needsRecovery {
                Button { Task { await model.recover() } } label: {
                    HStack(spacing: 7) { Icon(.undo, size: 15); Text("恢复睡眠设置") }.frame(maxWidth: .infinity)
                }
                .buttonStyle(AwakeButtonStyle(kind: .primary, size: size)).disabled(model.busy)
                .help("只撤销本应用的改动")
            } else {
                HStack(spacing: 8) {
                    Button {
                        Task { if model.hasSession { await model.stop() } else { await model.start() } }
                    } label: {
                        HStack(spacing: 7) {
                            if model.busy { ProgressView().controlSize(.small) }
                            else { Icon(model.hasSession ? .stop : .play, size: 15) }
                            Text(model.hasSession ? "停止" : "开始")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(AwakeButtonStyle(kind: model.hasSession ? .stop : .primary, size: size))
                    .disabled(model.busy)
                    .keyboardShortcut(.return, modifiers: .command)
                    if model.active && !model.unlimitedSession {
                        Button { Task { await model.extendSession() } } label: { Text("+15 分钟").frame(minWidth: compact ? 76 : 96) }
                            .buttonStyle(AwakeButtonStyle(kind: .secondary, size: size))
                            .disabled(model.busy || model.sessionSeconds + 900 > 86400)
                            .help("延长 15 分钟，总时长不超过 24 小时")
                    }
                }
            }
            if !model.message.isEmpty {
                Text(model.message).font(.system(size: 11.5)).foregroundStyle(AwakeStyle.text2)
                    .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
            }
        }
    }
}

/// Sits right under the lid switch, so turning it on shows what is missing.
struct AuthorizationCard: View {
    @ObservedObject var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if model.helperBuildEnabled {
                Text(model.helperNeedsApproval ? "等待在系统设置中允许" : "合盖需要安装后台组件").font(.system(size: 12.5, weight: .semibold))
                Text(model.helperNeedsApproval ? "在“系统设置 > 通用 > 登录项与扩展”中打开 KeepMyMacAwake，由你本人用触控 ID 或密码确认"
                                               : "合盖期间由它保持唤醒，结束后自动恢复睡眠设置")
                    .font(.system(size: 11.5)).foregroundStyle(AwakeStyle.text2).fixedSize(horizontal: false, vertical: true)
                HelperButton(model: model).buttonStyle(AwakeButtonStyle(kind: .primary, size: .small)).fixedSize()
            } else {
                Text(AppModel.unsignedLid).font(.system(size: 11.5)).foregroundStyle(AwakeStyle.text2).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .awakeWell(radius: 10)
    }
}

/// One action that matches the current helper state.
struct HelperButton: View {
    @ObservedObject var model: AppModel
    var body: some View {
        Button(model.helperNeedsApproval ? "前往系统设置授权" : model.helperNeedsInstall ? "安装后台组件" : "重新连接") {
            Task { await model.installHelper() }
        }
        .disabled(model.busy || model.hasSession)
    }
}

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @State private var confirmUninstall = false
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            group("通用") {
                ToggleRow(title: "菜单栏显示剩余时间", isOn: $model.showCountdown)
                RowDivider()
                ToggleRow(title: "登录时打开", isOn: Binding(get: { model.loginEnabled }, set: { model.setLogin($0) }))
                RowDivider()
                ToggleRow(title: "结束时通知", detail: model.notificationMessage,
                          isOn: Binding(get: { model.notifyOnEnd }, set: { enabled in Task { await model.setNotifications(enabled) } }))
            }
            group("后台组件") {
                OptionRow(glyph: .helper, title: "状态") {
                    if model.helperConnected {
                        HStack(spacing: 3) { Icon(.check, size: 13); Text(model.helperState).font(.system(size: 12, weight: .semibold)) }
                    } else {
                        Reading(text: model.helperState, warning: model.helperBuildEnabled)
                    }
                }
                .accessibilityElement(children: .combine)
                .help("合盖运行时由它保持唤醒，并在结束、退出或失联后恢复睡眠设置")
                if model.helperBuildEnabled {
                    RowDivider()
                    actionRow(title: model.helperNeedsApproval ? "系统授权" : model.helperNeedsInstall ? "安装" : "连接",
                              detail: model.helperNeedsApproval ? "需要你本人在系统设置中允许" : model.helperNeedsInstall ? "合盖运行前需要安装一次" : "状态不对时重新连接") {
                        HelperButton(model: model).buttonStyle(AwakeButtonStyle(kind: .secondary, size: .small))
                    }
                    RowDivider()
                    actionRow(title: "恢复睡眠设置", detail: "只撤销本应用的改动") {
                        Button("恢复") { Task { await model.recover() } }
                            .buttonStyle(AwakeButtonStyle(kind: .secondary, size: .small))
                            .disabled(model.busy || model.active).accessibilityLabel("恢复睡眠设置")
                    }
                    RowDivider()
                    actionRow(title: "卸载后台组件", detail: "当前会话将停止，合盖需要重新安装") {
                        Button("卸载…") { confirmUninstall = true }
                            .buttonStyle(AwakeButtonStyle(kind: .destructive, size: .small))
                            .disabled(model.busy).accessibilityLabel("卸载后台组件…")
                    }
                    RowDivider()
                    Text("删除 App 前请先卸载后台组件。合盖运行时请放在通风处。")
                        .font(.system(size: 11)).foregroundStyle(AwakeStyle.text3).fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 12).padding(.vertical, 9)
                } else {
                    RowDivider()
                    Text(AppModel.unsignedLid).font(.system(size: 11.5)).foregroundStyle(AwakeStyle.text2)
                        .fixedSize(horizontal: false, vertical: true).padding(.horizontal, 12).padding(.vertical, 10)
                }
            }
            if !model.message.isEmpty {
                Text(model.message).font(.system(size: 11.5)).foregroundStyle(AwakeStyle.text2).textSelection(.enabled).padding(.horizontal, 4)
            }
            group("关于") {
                HStack(spacing: 10) {
                    AppMark(size: 30)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("KeepMyMacAwake \(appVersion)").font(.system(size: 13, weight: .semibold))
                        Link("github.com/diguike/KeepMyMacAwake", destination: URL(string: "https://github.com/diguike/KeepMyMacAwake")!)
                            .font(.system(size: 11.5)).tint(AwakeStyle.warning)
                    }
                    Spacer()
                }
                .padding(.horizontal, 12).frame(height: 52)
                RowDivider()
                actionRow(title: "退出 KeepMyMacAwake", detail: "会先停止当前会话") {
                    Button("退出") { Task { await model.quit() } }
                        .buttonStyle(AwakeButtonStyle(kind: .secondary, size: .small)).disabled(model.busy)
                }
            }
        }
        .confirmationDialog("卸载后台组件？", isPresented: $confirmUninstall) {
            Button("卸载", role: .destructive) { Task { await model.removeHelper() } }
            Button("取消", role: .cancel) {}
        } message: {
            Text("当前会话将停止，合盖功能需要重新安装后才能使用。")
        }
    }
    /// Test hosts and `swift run` are not the app bundle; do not show their version.
    private var appVersion: String {
        guard Bundle.main.bundleIdentifier == "io.github.diguike.KeepMyMacAwake" else { return "开发版" }
        return Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "开发版"
    }
    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionTitle(text: title)
            VStack(alignment: .leading, spacing: 0) { content() }.frame(maxWidth: .infinity, alignment: .leading).awakeCard()
        }
    }
    /// A named action with a one-line consequence and its button on the right.
    private func actionRow<Action: View>(title: String, detail: String, @ViewBuilder action: () -> Action) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13))
                Text(detail).font(.system(size: 11)).foregroundStyle(AwakeStyle.text3).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            action()
        }
        .padding(.horizontal, 12).padding(.vertical, 8).frame(minHeight: 46)
    }
}
