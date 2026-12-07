import SwiftUI
import AppKit

@main struct ShiGuangApp: App {
    @StateObject private var store: AppStore
    @StateObject private var agent = AgentController()

    init() {
        if CommandLine.arguments.contains("--self-test") { SelfTests.run(); exit(0) }
        let store = AppStore()
        _store = StateObject(wrappedValue: store)
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("拾光 · 创作者 Agent") {
            RootView().environmentObject(store).environmentObject(agent)
                .onAppear { NSApp.activate(ignoringOtherApps: true) }
        }
        .defaultSize(width: 1220, height: 850)
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("关于拾光") {
                    NSApp.orderFrontStandardAboutPanel(options: [.applicationName: "拾光 · 端侧创作者 Agent", .applicationVersion: "2.1.1", .credits: NSAttributedString(string: "八阶段 Vlog 工作流；配套练习按内容计划分别记录；数据和平台 AI 诊断支持多截图本机识别。")])
                }
            }
        }
    }
}

