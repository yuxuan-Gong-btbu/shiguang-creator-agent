import SwiftUI
import AppKit
import UniformTypeIdentifiers
import ImageIO

typealias StoredState<Value> = SwiftUI.State<Value>

enum Palette {
    // 接近小红书的红白视觉，但不使用其商标或品牌素材。
    static let ink = Color(red: 0.12, green: 0.12, blue: 0.13)
    static let muted = Color(red: 0.47, green: 0.47, blue: 0.50)
    static let accent = Color(red: 1.00, green: 0.14, blue: 0.26)
    static let background = Color(red: 0.97, green: 0.97, blue: 0.98)
    static let sidebar = Color.white
    static let mint = Color(red: 1.00, green: 0.94, blue: 0.95)
    static let border = Color(red: 0.91, green: 0.91, blue: 0.92)
}

enum AppFont {
    // macOS 自带苹方，无需下载字体；与小红书常见的清爽中文无衬线观感接近。
    static func title(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .custom("PingFang SC", fixedSize: size).weight(weight)
    }
    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom("PingFang SC", fixedSize: size).weight(weight)
    }
}

enum Page: String, CaseIterable {
    case home = "Agent 工作台", board = "长期记忆", activities = "资料来源", plans = "内容任务", script = "Agent 运行", growth = "练习库", materials = "素材库", agent = "运行记录", review = "结果评测"
    static var allCases: [Page] { [.home, .activities, .plans, .script, .board, .review, .agent] }
    var icon: String {
        switch self { case .home: return "square.grid.2x2"; case .board: return "rectangle.3.group"; case .activities: return "safari"; case .plans: return "rectangle.and.pencil.and.ellipsis"; case .script: return "waveform.and.mic"; case .materials: return "photo.on.rectangle.angled"; case .growth: return "leaf"; case .agent: return "sparkles"; case .review: return "chart.xyaxis.line" }
    }
    var subtitle: String {
        switch self {
        case .home: return "一条任务，一次完成检索、生成、自评、改写与排期。"
        case .board: return "账号定位、历史表现与复盘结论构成可检索记忆。"
        case .activities: return "人工绑定活动与官方来源，不再依赖不稳定网页抓取。"
        case .plans: return "用真实经历备注定义任务输入与事实边界。"
        case .script: return "运行状态机，并查看端侧、云端、重试和工具轨迹。"
        case .materials: return "留下细节，让下一次表达有据可依。"
        case .growth: return "计划会自动带上练习；这里仅保存可选的拓展动作。"
        case .agent: return "查看 Agent 的运行结果与失败信息。"
        case .review: return "用发布结果校准 Rubric，并反哺下一次生成。"
        }
    }
}

struct Paper: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(22).background(.white, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Palette.border, lineWidth: 1))
            .shadow(color: Palette.ink.opacity(0.035), radius: 12, y: 4)
    }
}
extension View { func paper() -> some View { modifier(Paper()) } }

struct Tag: View {
    var text: String
    var tint: Color = Palette.accent
    var body: some View { Text(text).font(.system(size: 11, weight: .medium)).padding(.horizontal, 9).padding(.vertical, 5).foregroundStyle(tint).background(tint.opacity(0.09), in: Capsule()) }
}

struct EmptyCard: View {
    var symbol: String
    var title: String
    var description: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 30, weight: .light)).foregroundStyle(Palette.accent)
            Text(title).font(.headline)
            Text(description).font(.subheadline).foregroundStyle(Palette.muted).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity, minHeight: 200).paper()
    }
}

struct GuideAction {
    let step: String
    let title: String
    let detail: String
    let button: String
    let page: Page
}

struct RootView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var agent: AgentController
    @StoredState private var page: Page = .home
    @StoredState private var settings = false

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(page.rawValue).font(AppFont.title(25))
                        Text(page.subtitle).font(.system(size: 12)).foregroundStyle(Palette.muted)
                    }
                    Spacer()
                    Label("北京 · 业余创作", systemImage: "location").font(.system(size: 11)).foregroundStyle(Palette.muted)
                }.padding(.horizontal, 32).padding(.top, 29).padding(.bottom, 23)
                Divider().opacity(0.4)
                Group {
                    switch page {
                    case .home: DashboardView(page: $page)
                    case .board: LongRangeBoardView()
                    case .activities: ActivitiesView()
                    case .plans: PlansView()
                    case .script: ScriptStudioView()
                    case .materials: MaterialsView()
                    case .growth: GrowthView()
                    case .agent: AgentView(openSettings: { settings = true })
                    case .review: PerformanceReviewView()
                    }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }.background(Palette.background)
        }
        .foregroundStyle(Palette.ink)
        .font(AppFont.body(13))
        .tint(Palette.accent)
        .frame(minWidth: 1080, minHeight: 720)
        .preferredColorScheme(.light)
        .sheet(isPresented: $settings) { SettingsView() }
        .alert("需要留意", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
            Button("知道了") { store.error = nil }
        } message: { Text(store.error ?? "") }
        .overlay(alignment: .bottom) {
            if let notice = store.notice {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.accent)
                    Text(notice).font(.system(size: 12))
                    Button { store.notice = nil } label: { Image(systemName: "xmark") }.buttonStyle(.plain)
                }.padding(14).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12)).shadow(color: .black.opacity(0.08), radius: 12).padding(.bottom, 22)
                    .task(id: notice) { try? await Task.sleep(for: .seconds(5)); if !Task.isCancelled { store.notice = nil } }
            }
        }
        .onChange(of: store.data) { _, _ in store.save() }
        .task { if !agent.connected { await agent.connect(store: store) } }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 11) {
                Image(systemName: "viewfinder.circle.fill").font(.system(size: 32, weight: .light)).foregroundStyle(Palette.accent)
                VStack(alignment: .leading, spacing: 3) {
                    Text("拾光").font(AppFont.title(23, weight: .bold)).tracking(2)
                    Text("YOUR CREATIVE COMPANION").font(.system(size: 7, weight: .medium)).tracking(0.8).foregroundStyle(Palette.muted)
                }
            }.padding(.top, 38).padding(.bottom, 42).padding(.horizontal, 24)
            Text("我的创作空间").font(.system(size: 10, weight: .medium)).foregroundStyle(Palette.muted).padding(.horizontal, 25).padding(.bottom, 13)
            ForEach(Page.allCases, id: \.self) { item in
                Button { page = item } label: {
                    HStack(spacing: 13) {
                        Image(systemName: item.icon).font(.system(size: 16)).frame(width: 20)
                        Text(item.rawValue).font(.system(size: 13, weight: page == item ? .semibold : .regular))
                        Spacer()
                        if page == item { Circle().fill(Palette.accent).frame(width: 5, height: 5) }
                    }.padding(.horizontal, 15).padding(.vertical, 13)
                        .foregroundStyle(page == item ? Palette.accent : Palette.ink.opacity(0.68))
                        .background(page == item ? Palette.mint : .clear, in: RoundedRectangle(cornerRadius: 10))
                }.buttonStyle(.plain).padding(.horizontal, 12).padding(.bottom, 5)
            }
            Spacer()
            Button { settings = true } label: {
                HStack { Image(systemName: "slider.horizontal.3"); Text("偏好与 AI 连接"); Spacer() }.font(.system(size: 11)).foregroundStyle(Palette.muted).padding(.horizontal, 25).padding(.vertical, 17)
            }.buttonStyle(.plain)
            Text("拾光 2.1.1  ·  Vlog 工作流").font(.system(size: 9, weight: .medium)).foregroundStyle(Palette.muted.opacity(0.7)).padding(.horizontal, 25).padding(.bottom, 18)
        }.frame(width: 214).background(Palette.sidebar)
            .overlay(alignment: .trailing) { Rectangle().fill(Palette.border).frame(width: 1) }
    }
}

struct DashboardView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var agent: AgentController
    @Binding var page: Page
    var primaryPlan: ContentPlan? { store.data.plans.first(where: { !["已发布", "已复盘"].contains($0.stage) }) }
    var nextAction: GuideAction {
        if store.data.plans.isEmpty {
            return GuideAction(step: "01 · 选题输入", title: "先建立一条内容任务", detail: "只填写一个问题和真实经历备注；事实不足可以明确留空，Agent 不会替你编造。", button: "建立内容任务", page: .plans)
        }
        if let plan = primaryPlan {
            let stage = plan.productionStage ?? "选题构思"
            let details: [String: String] = [
                "选题构思": "先把这条内容真正要回答的问题缩小到一个。",
                "大纲与脚本": "分别完成故事大纲与口播 / 后期配音稿；需要时再让 Agent 检索和自评。",
                "拍摄收集素材": "按镜头清单收集足以讲清故事的真实素材，不要求现场说完。",
                "粗剪串联故事": "只做镜头取舍与排序，先让没有包装的视频也能看懂。",
                "精剪与包装": "处理节奏、字幕、音乐和声音，记录最终改动。",
                "发布前自检": "总结成片事实并完成隐私、字幕、音量和封面检查。",
                "上传发布": "生成与口播不同的发布正文，确认后再手动上传。"
            ]
            return GuideAction(step: "Vlog · \(stage)", title: "继续《\(plan.title)》", detail: details[stage] ?? "完成当前制作阶段，再进入下一步。", button: "继续当前步骤", page: .plans)
        }
        if let plan = store.data.plans.first(where: { $0.stage == "已发布" }) {
            let snapshots = (store.data.performanceSnapshots ?? []).filter { $0.planID == plan.id }
            let hasPlatformReview = !(plan.platformAIReview ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            if snapshots.isEmpty && !hasPlatformReview { return GuideAction(step: "07 · 数据复盘", title: "导入数据或 AI 诊断截图", detail: "绑定《\(plan.title)》，两类资料都可以一次拖入多张截图并本地识别。", button: "导入复盘资料", page: .review) }
            return GuideAction(step: "07 · 数据复盘", title: "让 Agent 复盘这条作品", detail: "对比增长曲线和同主线历史作品，沉淀下一篇的约束。", button: "生成作品复盘", page: .review)
        }
        return GuideAction(step: "新一轮", title: "把复盘经验带进下一条任务", detail: "新建内容任务后，历史复盘会通过 memory.search 自动召回。", button: "新建内容任务", page: .plans)
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 23) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack { Tag(text: "唯一下一步"); Spacer(); Text(nextAction.step).font(.system(size: 11, weight: .semibold)).foregroundStyle(Palette.accent) }
                    Text(nextAction.title).font(AppFont.title(28))
                    Text(nextAction.detail).font(.system(size: 13)).foregroundStyle(Palette.muted).lineSpacing(5)
                    HStack {
                        workflowStrip
                        Spacer()
                        Button { page = nextAction.page } label: { Label(nextAction.button, systemImage: "arrow.up.right") }.buttonStyle(.borderedProminent).controlSize(.large)
                    }
                }.padding(28).background(.white, in: RoundedRectangle(cornerRadius: 20)).overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.accent.opacity(0.12)))
                CalendarScheduleView()
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Agent Core 状态").font(.system(size: 19, weight: .semibold))
                            Text("这里显示真实路由和评测状态，不用“AI”两个字掩盖降级结果。")
                                .font(.system(size: 12)).foregroundStyle(Palette.muted)
                        }
                        Spacer()
                        Button("查看运行记录") { page = .agent }
                    }
                    HStack(spacing: 12) {
                        coreStatus("端侧模型", FoundationLocalModel.availabilityText, "cpu")
                        coreStatus("最近路由", agent.pipelineRoute, "arrow.triangle.branch")
                        coreStatus("评测清单", "30 条 · 10 条待人工校准", "checklist")
                    }
                    if agent.isRunning { HStack { ProgressView().controlSize(.small); Text(agent.status).font(.system(size: 11)).foregroundStyle(Palette.muted) } }
                }.padding(22).background(.white.opacity(0.88), in: RoundedRectangle(cornerRadius: 18))
                if let plan = primaryPlan {
                    VStack(alignment: .leading, spacing: 17) {
                        HStack { Tag(text: "当前主线"); Spacer(); Tag(text: plan.productionStage ?? plan.stage, tint: Palette.muted) }
                        Text(plan.title).font(AppFont.title(28, weight: .medium)).lineLimit(2)
                        Text(plan.angle).font(.system(size: 13)).foregroundStyle(Palette.ink.opacity(0.7)).lineSpacing(5).lineLimit(3)
                        Text(plan.notes.isEmpty ? "真实笔记尚未补充：Agent 会保留事实占位符。" : "已准备真实笔记 \(plan.notes.count) 字，将通过 notes.search 注入。")
                            .font(.system(size: 11, weight: .medium)).foregroundStyle(plan.notes.isEmpty ? .orange : Palette.accent)
                        HStack {
                            Text(plan.targetDate.isEmpty ? "排期：待确认" : "排期：\(plan.targetDate)").font(.system(size: 11)).foregroundStyle(Palette.muted)
                            Spacer()
                            Button("运行 Agent") { page = .script }
                            Button { page = .plans } label: { Label("继续制作", systemImage: "arrow.up.right") }.buttonStyle(.borderedProminent)
                        }
                    }.padding(30).frame(maxWidth: .infinity, alignment: .leading).background(Palette.mint, in: RoundedRectangle(cornerRadius: 20))
                } else {
                    HStack {
                        VStack(alignment: .leading, spacing: 12) {
                            Tag(text: "当前没有主线")
                            Text("先选一个真实问题，\n只推进这一篇。").font(AppFont.title(28, weight: .medium)).lineSpacing(6)
                            Button { page = .plans } label: { Label("建立第一条主线", systemImage: "arrow.up.right") }.buttonStyle(.borderedProminent)
                        }
                        Spacer(); Image(systemName: "scope").font(.system(size: 64, weight: .ultraLight)).foregroundStyle(Palette.accent)
                    }.padding(30).background(Palette.mint, in: RoundedRectangle(cornerRadius: 20))
                }
            }.padding(30)
        }
    }
    private var workflowStrip: some View {
        HStack(spacing: 5) {
            ForEach(["选题", "脚本", "拍摄", "粗剪", "精剪", "自检", "发布", "复盘"], id: \.self) { item in
                Text(item).font(.system(size: 9, weight: .medium)).foregroundStyle(Palette.muted)
                if item != "复盘" { Image(systemName: "chevron.right").font(.system(size: 7)).foregroundStyle(Palette.muted.opacity(0.6)) }
            }
        }
    }
    private func coreStatus(_ title: String, _ value: String, _ icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon).font(.system(size: 10, weight: .semibold)).foregroundStyle(Palette.muted)
            Text(value).font(.system(size: 12, weight: .semibold)).lineLimit(2)
        }.padding(14).frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .background(Palette.background, in: RoundedRectangle(cornerRadius: 12))
    }
    private func discoveryButton(_ title: String, _ subtitle: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 9) {
                Image(systemName: icon).font(.system(size: 20)).foregroundStyle(Palette.accent)
                Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Palette.ink)
                Text(subtitle).font(.system(size: 10)).foregroundStyle(Palette.muted).lineLimit(2)
            }.frame(maxWidth: .infinity, minHeight: 78, alignment: .leading).padding(14)
                .background(Palette.mint.opacity(0.45), in: RoundedRectangle(cornerRadius: 13))
        }.buttonStyle(.plain).disabled(agent.isRunning || !agent.connected)
    }
    private func metric(_ title: String, _ value: String, _ symbol: String, _ caption: String) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack { Text(title).font(.system(size: 12)).foregroundStyle(Palette.muted); Spacer(); Image(systemName: symbol).foregroundStyle(Palette.accent) }
            Text(value).font(.system(size: 27, weight: .medium, design: .rounded))
            Text(caption).font(.system(size: 10)).foregroundStyle(Palette.muted)
        }.frame(maxWidth: .infinity, alignment: .leading).paper()
    }
    private func actionRow(_ number: String, _ title: String, _ subtitle: String, _ destination: Page) -> some View {
        Button { page = destination } label: {
            HStack(spacing: 13) {
                Text(number).font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundStyle(Palette.accent).frame(width: 30, height: 35).background(Palette.mint.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
                VStack(alignment: .leading, spacing: 5) { Text(title).font(.system(size: 12, weight: .medium)); Text(subtitle).font(.system(size: 10)).foregroundStyle(Palette.muted) }
                Spacer(); Image(systemName: "arrow.up.right").font(.system(size: 11)).foregroundStyle(Palette.muted)
            }.contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

struct LongRangeBoardView: View {
    @EnvironmentObject var store: AppStore
    @StoredState private var selected: UUID?
    @StoredState private var addingLine = false
    @StoredState private var editingLine: Storyline?
    @StoredState private var deletingLine: Storyline?
    @StoredState private var addingTopic = false
    @StoredState private var editingTopic: QuarterlyTopic?
    @StoredState private var deletingTopic: QuarterlyTopic?
    var lines: [Storyline] { store.data.storylines ?? [] }
    var topics: [QuarterlyTopic] { store.data.quarterlyTopics ?? [] }
    var currentLine: Storyline? { lines.first(where: { $0.id == (selected ?? lines.first?.id) }) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("主题主线").font(.system(size: 18, weight: .semibold))
                        Text("这里看长期积累，不把临时任务堆成新的待办。").font(.system(size: 11)).foregroundStyle(Palette.muted)
                    }
                    Spacer(); Button { addingLine = true } label: { Label("新建主线", systemImage: "plus") }.buttonStyle(.borderedProminent)
                }
                if lines.isEmpty {
                    EmptyCard(symbol: "rectangle.3.group", title: "还没有主题主线", description: "建立一个系列，再把相关内容计划挂进来。")
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(lines) { line in
                                Button { selected = line.id } label: {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text(line.title).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                                        Text("\(line.planIDs.count) 条相关计划").font(.system(size: 10)).foregroundStyle(Palette.muted)
                                    }.padding(16).frame(width: 230, alignment: .leading)
                                        .background((selected ?? lines.first?.id) == line.id ? Palette.mint : .white, in: RoundedRectangle(cornerRadius: 13))
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                    if let line = currentLine {
                        StorylineDetail(line: line, onEdit: { editingLine = line }, onDelete: { deletingLine = line })
                    }
                }
                Divider().opacity(0.5)
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("季度选题池").font(.system(size: 18, weight: .semibold))
                        Text("Agent 搜集活动时会优先匹配这些方向，但仍以官方来源和真实可参与性为先。")
                            .font(.system(size: 11)).foregroundStyle(Palette.muted)
                    }
                    Spacer(); Button { addingTopic = true } label: { Label("添加方向", systemImage: "plus") }
                }
                if topics.isEmpty {
                    EmptyCard(symbol: "tray", title: "选题池还是空的", description: "放入本季度真正想探索的两三个方向即可。")
                } else {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        ForEach(topics) { topic in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack { Tag(text: topic.quarter); Spacer(); Button { editingTopic = topic } label: { Image(systemName: "pencil") }.buttonStyle(.plain); Button { deletingTopic = topic } label: { Image(systemName: "trash").foregroundStyle(.red.opacity(0.7)) }.buttonStyle(.plain) }
                                Text(topic.title).font(.system(size: 15, weight: .semibold))
                                Text(topic.keywords).font(.system(size: 11)).foregroundStyle(Palette.muted).lineLimit(3)
                            }.paper()
                        }
                    }
                }
            }.padding(30)
        }
        .sheet(isPresented: $addingLine) { StorylineEditor(storyline: nil) }
        .sheet(item: $editingLine) { StorylineEditor(storyline: $0) }
        .sheet(isPresented: $addingTopic) { QuarterlyTopicEditor(topic: nil) }
        .sheet(item: $editingTopic) { QuarterlyTopicEditor(topic: $0) }
        .alert("删除这条主题主线？", isPresented: Binding(get: { deletingLine != nil }, set: { if !$0 { deletingLine = nil } })) {
            Button("取消", role: .cancel) { deletingLine = nil }
            Button("删除", role: .destructive) { if let deletingLine { store.deleteStoryline(deletingLine.id); if selected == deletingLine.id { selected = nil } }; self.deletingLine = nil }
        } message: { Text("相关内容计划、素材和练习仍会保留。") }
        .alert("删除这个季度选题？", isPresented: Binding(get: { deletingTopic != nil }, set: { if !$0 { deletingTopic = nil } })) {
            Button("取消", role: .cancel) { deletingTopic = nil }
            Button("删除", role: .destructive) { if let deletingTopic { store.deleteQuarterlyTopic(deletingTopic.id) }; self.deletingTopic = nil }
        }
    }
}

struct StorylineDetail: View {
    @EnvironmentObject var store: AppStore
    let line: Storyline
    let onEdit: () -> Void
    let onDelete: () -> Void
    var plans: [ContentPlan] { line.planIDs.compactMap { id in store.data.plans.first(where: { $0.id == id }) } }
    var completed: Int { plans.filter { ["已发布", "已复盘"].contains($0.stage) }.count }
    var materials: [Material] { store.data.materials.filter { material in material.planID.map { line.planIDs.contains($0) } ?? false } }
    var practiceIDs: Set<UUID> { Set(plans.flatMap { $0.practiceIDs ?? [] }) }
    var completedPracticeIDs: Set<UUID> { Set(plans.flatMap { $0.completedPracticeIDs ?? [] }) }
    var practiced: [Exercise] { store.data.exercises.filter { practiceIDs.contains($0.id) && completedPracticeIDs.contains($0.id) } }
    var latestSnapshots: [PerformanceSnapshot] { plans.compactMap { plan in (store.data.performanceSnapshots ?? []).filter { $0.planID == plan.id }.sorted { $0.capturedAt < $1.capturedAt }.last } }
    var averageFavoriteRate: Double { latestSnapshots.isEmpty ? 0 : latestSnapshots.map { $0.views > 0 ? Double($0.favorites) / Double($0.views) : 0 }.reduce(0, +) / Double(latestSnapshots.count) }
    var averageInteractionRate: Double { latestSnapshots.isEmpty ? 0 : latestSnapshots.map(\.interactionRate).reduce(0, +) / Double(latestSnapshots.count) }
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 7) { Text(line.title).font(AppFont.title(24)); Text(line.summary).font(.system(size: 12)).foregroundStyle(Palette.muted).lineSpacing(5) }
                Spacer(); Button("编辑", action: onEdit); Button("删除", role: .destructive, action: onDelete)
            }
            ProgressView(value: Double(completed), total: Double(max(1, plans.count)))
            Text(plans.isEmpty ? "先挂入一条内容计划，这条主线才会开始积累。" : "已完成记录 \(completed) / \(plans.count) 条")
                .font(.system(size: 10)).foregroundStyle(Palette.muted)
            HStack(spacing: 12) {
                boardMetric("完成记录", "\(completed)", "checkmark.circle", "以“已发布”为完成")
                boardMetric("已练技能", "\(Set(practiced.map(\.skill)).count)", "figure.mind.and.body", practiced.isEmpty ? "尚未标记完成" : practiced.map(\.skill).uniqueJoined)
                boardMetric("素材库存", "\(materials.count)", "photo.stack", materialSummary)
            }
            HStack(spacing: 12) {
                boardMetric("系列平均收藏率", percent(averageFavoriteRate), "bookmark", latestSnapshots.isEmpty ? "等待发布数据" : "按每篇最新快照计算")
                boardMetric("系列平均互动率", percent(averageInteractionRate), "bubble.left.and.bubble.right", latestSnapshots.isEmpty ? "等待发布数据" : "赞藏评 / 播放阅读")
            }
            Divider()
            Text("这条主线下的计划").font(.system(size: 14, weight: .semibold))
            if plans.isEmpty { Text("编辑主线，把已有内容计划勾选进来。").font(.system(size: 11)).foregroundStyle(Palette.muted) }
            ForEach(plans) { plan in
                HStack(spacing: 12) {
                    Tag(text: plan.stage)
                    VStack(alignment: .leading, spacing: 4) { Text(plan.title).font(.system(size: 12, weight: .medium)); Text("\(plan.completedShots.count)/\(plan.shots.count) 项记录准备完成 · \((plan.practiceIDs ?? []).count) 个配套练习").font(.system(size: 10)).foregroundStyle(Palette.muted) }
                    Spacer(); Text(plan.targetDate).font(.system(size: 10)).foregroundStyle(Palette.muted)
                }.padding(12).background(Palette.background, in: RoundedRectangle(cornerRadius: 10))
            }
            if !practiced.isEmpty {
                Text("已经练过").font(.system(size: 14, weight: .semibold))
                FlowLayout(items: practiced.map { "\($0.skill) · \($0.title)" })
            }
        }.paper()
    }
    private var materialSummary: String {
        if materials.isEmpty { return "还没有关联素材" }
        let groups = Dictionary(grouping: materials, by: \.kind).map { "\($0.key) \($0.value.count)" }.sorted()
        return groups.joined(separator: " · ")
    }
    private func percent(_ value: Double) -> String { String(format: "%.2f%%", value * 100) }
    private func boardMetric(_ title: String, _ value: String, _ icon: String, _ caption: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack { Label(title, systemImage: icon).font(.system(size: 10)).foregroundStyle(Palette.muted); Spacer() }
            Text(value).font(.system(size: 24, weight: .medium, design: .rounded))
            Text(caption).font(.system(size: 9)).foregroundStyle(Palette.muted).lineLimit(2)
        }.padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Palette.mint.opacity(0.35), in: RoundedRectangle(cornerRadius: 11))
    }
}

struct FlowLayout: View {
    let items: [String]
    var body: some View { HStack(spacing: 8) { ForEach(items, id: \.self) { Tag(text: $0) }; Spacer() } }
}

private extension Array where Element == String {
    var uniqueJoined: String { Array(Set(self)).sorted().joined(separator: "、") }
}

struct ActivitiesView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var agent: AgentController
    @StoredState private var query = ""
    @StoredState private var filter = "全部"
    @StoredState private var adding = false
    @StoredState private var editing: Activity?
    @StoredState private var searching = false
    @StoredState private var hits: [SearchHit] = []
    @StoredState private var deleting: Activity?
    @StoredState private var farExpanded = false
    @StoredState private var archiveExpanded = false
    var items: [Activity] {
        store.data.activities.filter { activity in
            (filter == "全部" || (filter == "已收藏" && activity.saved) || (filter == "真实活动" && !activity.isExample) || (filter == "示例" && activity.isExample)) &&
            (query.isEmpty || (activity.title + activity.location + activity.category).localizedCaseInsensitiveContains(query))
        }.sorted { sortDate(for: $0) < sortDate(for: $1) }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 10) {
                    HStack { Image(systemName: "magnifyingglass").foregroundStyle(Palette.muted); TextField("筛选已录入的活动或官方来源", text: $query).textFieldStyle(.plain) }.padding(12).background(.white, in: RoundedRectangle(cornerRadius: 10))
                    Button { adding = true } label: { Label("人工录入来源", systemImage: "plus") }.buttonStyle(.borderedProminent)
                }
                HStack(spacing: 10) {
                    Image(systemName: "link.badge.plus").foregroundStyle(Palette.accent)
                    Text("只保存人工确认的活动信息与官方 HTTPS 链接；Agent 检索时会优先使用这些来源。")
                        .font(.system(size: 11)).foregroundStyle(Palette.muted)
                    Spacer()
                }.padding(14).background(Palette.mint.opacity(0.42), in: RoundedRectangle(cornerRadius: 12))
                HStack(spacing: 8) {
                    ForEach(["全部", "真实活动", "已收藏", "示例"], id: \.self) { option in
                        Button { filter = option } label: { Text(option).font(.system(size: 12)).padding(.horizontal, 14).padding(.vertical, 7).background(filter == option ? Palette.accent : .white, in: Capsule()).foregroundStyle(filter == option ? .white : Palette.muted) }.buttonStyle(.plain)
                    }
                    Spacer()
                    Text("来源可追溯 · 报名需确认").font(.system(size: 10)).foregroundStyle(Palette.muted)
                }
                if !hits.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack { Text("公开网页线索").font(.headline); Spacer(); Button("收起") { hits = [] } }
                        Text("搜索摘要尚未核验日期或名额。打开原文确认后，再添加为活动。")
                            .font(.system(size: 11)).foregroundStyle(Palette.muted)
                        ForEach(hits) { hit in
                            HStack {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(hit.title).font(.system(size: 12, weight: .medium)).lineLimit(2)
                                    Text(hit.snippet).font(.system(size: 11)).foregroundStyle(Palette.muted).lineLimit(2)
                                }
                                Spacer()
                                Button("查看来源") { if let url = URL(string: hit.url), ["https", "http"].contains(url.scheme ?? "") { NSWorkspace.shared.open(url) } }
                                Button("整理为活动") { editing = Activity(title: hit.title, date: "待核实", location: "待核实", category: "科技活动", duration: "待核实", cost: "待核实", source: hit.url, detail: hit.snippet) }
                            }
                            Divider()
                        }
                    }.paper()
                }
                if items.isEmpty { EmptyCard(symbol: "safari", title: "还没有匹配的活动", description: "可以添加你找到的活动，或收集公开网页线索。") }
                let recent = items.filter { bucket(for: $0) == 0 }
                let far = items.filter { bucket(for: $0) == 1 }
                let archive = items.filter { bucket(for: $0) == 2 }
                if !recent.isEmpty {
                    HStack { Label("近期可冲", systemImage: "bolt.fill").font(.system(size: 15, weight: .semibold)); Tag(text: "\(recent.count)") }
                    activityGrid(recent)
                }
                if !far.isEmpty {
                    DisclosureGroup(isExpanded: $farExpanded) {
                        activityGrid(far).padding(.top, 14)
                    } label: {
                        HStack { Label("远期备选", systemImage: "calendar.badge.clock").font(.system(size: 15, weight: .semibold)); Tag(text: "\(far.count)"); Spacer(); Text("2027 等远期活动默认收起").font(.system(size: 10)).foregroundStyle(Palette.muted) }
                    }.padding(17).background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: 14))
                }
                if !archive.isEmpty {
                    DisclosureGroup(isExpanded: $archiveExpanded) {
                        activityGrid(archive).padding(.top, 14)
                    } label: {
                        HStack { Label("归档参考", systemImage: "archivebox").font(.system(size: 15, weight: .semibold)); Tag(text: "\(archive.count)") }
                    }.padding(17).background(.white.opacity(0.5), in: RoundedRectangle(cornerRadius: 14))
                }
            }.padding(30)
        }
        .sheet(isPresented: $adding) { ActivityEditor(activity: nil) }
        .sheet(item: $editing) { activity in ActivityEditor(activity: activity) }
        .alert("删除这个活动？", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
            Button("取消", role: .cancel) { deleting = nil }
            Button("删除", role: .destructive) { if let deleting { store.deleteActivity(deleting.id) }; self.deleting = nil }
        } message: { Text("活动记录会删除；已经创建的内容计划会保留。") }
    }
    private func activityGrid(_ activities: [Activity]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 18) {
            ForEach(activities) { activity in
                VStack(alignment: .leading, spacing: 13) {
                    HStack {
                        if let decision = activity.decision { Tag(text: decision, tint: decision == "首选" ? Palette.accent : Palette.muted) }
                        Tag(text: activity.category, tint: Palette.muted)
                        Spacer()
                        Image(systemName: activity.source.isEmpty ? "shield.slash" : "checkmark.shield")
                            .foregroundStyle(activity.status.contains("待核验") || activity.status.contains("未开放") ? .orange : Palette.accent)
                            .help(verificationHelp(for: activity))
                        Button { if let index = store.data.activities.firstIndex(where: { $0.id == activity.id }) { store.data.activities[index].saved.toggle() } } label: { Image(systemName: activity.saved ? "bookmark.fill" : "bookmark").foregroundStyle(Palette.accent) }.buttonStyle(.plain).help("收藏活动")
                        Button { deleting = activity } label: { Image(systemName: "trash").foregroundStyle(.red.opacity(0.7)) }.buttonStyle(.plain).help("删除活动")
                    }
                    Text(activity.title).font(.system(size: 18, weight: .semibold)).lineLimit(2).frame(minHeight: 45, alignment: .topLeading)
                    if let line = store.data.plans.first(where: { $0.activityID == activity.id }).flatMap({ store.storyline(forPlanID: $0.id) }) ?? store.data.storylines?.first {
                        Label("归属主线：\(line.title)", systemImage: "rectangle.3.group").font(.system(size: 10)).foregroundStyle(Palette.muted)
                    }
                    Label(activity.date, systemImage: "calendar")
                    Label(activity.location, systemImage: "location")
                    decisionDimension("scope", "匹配度", activity.matchAssessment ?? "尚未经过新版权衡；可以重新运行 GPT 智能搜集。")
                    decisionDimension("clock", "成本", activity.costAssessment ?? "时间：\(activity.duration)；费用：\(activity.cost)。")
                    decisionDimension("camera", "产出上限", activity.outputAssessment ?? activity.detail)
                    Divider()
                    HStack {
                        Button("选它，创建计划") { store.addPlan(for: activity) }.buttonStyle(.borderedProminent)
                        Spacer(); Button("详情 / 编辑") { editing = activity }
                    }
                }.font(.system(size: 12)).frame(maxWidth: .infinity, alignment: .leading).paper()
            }
        }
    }
    private func decisionDimension(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: icon).frame(width: 16).foregroundStyle(Palette.accent)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 10, weight: .semibold)).foregroundStyle(Palette.accent)
                Text(text).font(.system(size: 11)).foregroundStyle(Palette.muted).lineSpacing(3).lineLimit(3)
            }
        }.padding(9).frame(maxWidth: .infinity, alignment: .leading).background(Palette.background, in: RoundedRectangle(cornerRadius: 9))
    }
    private func bucket(for activity: Activity) -> Int {
        if activity.isExample || activity.status.contains("已关闭") { return 2 }
        if activity.status.contains("尚未开放") || activity.status.contains("长期关注") { return 1 }
        let currentYear = Calendar.current.component(.year, from: Date())
        if let match = activity.date.range(of: #"20\d{2}"#, options: .regularExpression), let year = Int(activity.date[match]) {
            if year < currentYear { return 2 }
            if year > currentYear { return 1 }
        }
        if let match = activity.date.range(of: #"\d{4}-\d{2}-\d{2}"#, options: .regularExpression) {
            let formatter = DateFormatter(); formatter.dateFormat = "yyyy-MM-dd"; formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
            if let date = formatter.date(from: String(activity.date[match])) {
                if date < Calendar.current.startOfDay(for: Date()) { return 2 }
                if let horizon = Calendar.current.date(byAdding: .day, value: 60, to: Date()), date > horizon { return 1 }
            }
        }
        return 0
    }
    private func sortDate(for activity: Activity) -> Date {
        let candidates: [(String, String)] = [
            (#"\d{4}-\d{2}-\d{2}"#, "yyyy-MM-dd"),
            (#"\d{4}年\d{1,2}月\d{1,2}日"#, "yyyy年M月d日"),
            (#"\d{4}/\d{1,2}/\d{1,2}"#, "yyyy/M/d")
        ]
        for (pattern, format) in candidates {
            if let range = activity.date.range(of: pattern, options: .regularExpression) {
                let formatter = DateFormatter(); formatter.dateFormat = format; formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
                if let date = formatter.date(from: String(activity.date[range])) { return date }
            }
        }
        if let range = activity.date.range(of: #"20\d{2}"#, options: .regularExpression), let year = Int(activity.date[range]), let date = Calendar.current.date(from: DateComponents(year: year, month: 1, day: 1)) { return date }
        return .distantFuture
    }
    private func verificationHelp(for activity: Activity) -> String {
        let source = URL(string: activity.source)?.host ?? "未关联官网"
        let advice: String
        if activity.status.contains("尚未开放") { advice = "志愿招募尚未发布，建议暂缓报名并按月查看。" }
        else if activity.status.contains("长期关注") { advice = "这是远期观察项，等官方发布新一届招募。" }
        else if activity.status.contains("待核验") { advice = "日期、报名状态或名额仍需打开官网确认。" }
        else { advice = "信息已保存，行动前仍建议复核官网。" }
        return "来源：\(source)\n状态：\(activity.status)\n\(advice)"
    }
    private func search() {
        searching = true
        Task {
            defer { searching = false }
            do {
                let date = Date().formatted(.dateTime.year().month())
                hits = try await WebCollector.search(query.isEmpty ? "\(date) 北京 计算机 AI 活动 展会 志愿者 报名" : query + " 北京 线上 活动 报名")
                if hits.isEmpty { store.notice = "暂未找到线索，可换一个关键词或手动添加活动。" }
            } catch { store.error = error.localizedDescription }
        }
    }
}

struct PlansView: View {
    @EnvironmentObject var store: AppStore
    @StoredState private var selected: UUID?
    @StoredState private var adding = false
    @StoredState private var deleting: ContentPlan?
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack { Text("\(store.data.plans.count) 个计划 · 所有修改自动保存").font(.system(size: 12)).foregroundStyle(Palette.muted); Spacer(); Button { adding = true } label: { Label("新建计划", systemImage: "plus") }.buttonStyle(.borderedProminent) }
            if store.data.plans.isEmpty {
                EmptyCard(symbol: "rectangle.and.pencil.and.ellipsis", title: "下一篇内容，从一个问题开始", description: "可以从活动卡片创建拍摄清单，也可以直接新建自己的计划。")
                Spacer()
            } else {
                HStack(alignment: .top, spacing: 20) {
                    ScrollView {
                        VStack(spacing: 10) {
                            ForEach(store.data.plans) { plan in
                                Button { selected = plan.id } label: {
                                    VStack(alignment: .leading, spacing: 9) {
                                        HStack { Tag(text: plan.stage); if let line = store.storyline(forPlanID: plan.id) { Tag(text: line.title, tint: Palette.muted) } }
                                        Text(plan.title).font(.system(size: 13, weight: .medium)).multilineTextAlignment(.leading).lineLimit(3)
                                        Text("\(plan.format)\(plan.formatConfirmed == true ? "" : " · 未确认") · \(plan.completedShots.count)/\(plan.shots.count) 项准备完成").font(.system(size: 10)).foregroundStyle(Palette.muted)
                                    }.padding(16).frame(maxWidth: .infinity, alignment: .leading).background((selected ?? store.data.plans.first?.id) == plan.id ? Palette.mint : .white, in: RoundedRectangle(cornerRadius: 12))
                                }.buttonStyle(.plain)
                            }
                        }
                    }.frame(width: 215)
                    if let index = store.data.plans.firstIndex(where: { $0.id == (selected ?? store.data.plans.first?.id) }) {
                        PlanDetail(plan: $store.data.plans[index], onDelete: { deleting = store.data.plans[index] }).id(store.data.plans[index].id)
                    }
                }
            }
        }.padding(30)
        .sheet(isPresented: $adding) { NewPlanView { id in selected = id } }
        .alert("删除这个内容计划？", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
            Button("取消", role: .cancel) { deleting = nil }
            Button("删除", role: .destructive) {
                if let deleting { store.deletePlan(deleting.id); if selected == deleting.id { selected = nil } }
                self.deleting = nil
            }
        } message: { Text("计划和它的 AI 改进记录会删除；已导入素材会保留并取消关联。") }
    }
}

struct PlanDetail: View {
    @EnvironmentObject var store: AppStore
    @Binding var plan: ContentPlan
    var onDelete: () -> Void
    @StoredState private var section = "配套练习"
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 9) {
                        TextField("内容标题", text: $plan.title).font(AppFont.title(25)).textFieldStyle(.plain)
                        HStack { Tag(text: plan.stage); if let line = store.storyline(forPlanID: plan.id) { Tag(text: line.title, tint: Palette.muted) } }
                    }
                    Spacer()
                    Text("\(plan.completedShots.count)/\(plan.shots.count) 项记录完成").font(.system(size: 11, weight: .medium)).foregroundStyle(Palette.accent)
                }
                ProductionWorkflowView(plan: $plan)
                Text("辅助信息").font(.system(size: 12, weight: .semibold)).foregroundStyle(Palette.muted)
                Picker("", selection: $section) {
                    ForEach(["配套练习", "素材事实", "行程安排", "基础设置"], id: \.self) { Text($0) }
                }.pickerStyle(.segmented)

                if section == "配套练习" {
                    HStack { fieldTitle("本次配套练习"); Spacer(); Button("重新匹配") { store.attachBestExercises(to: plan.id); store.save() } }
                    let practices = (plan.practiceIDs ?? []).compactMap { id in store.data.exercises.first(where: { $0.id == id }) }
                    ForEach(Array(practices.enumerated()), id: \.element.id) { offset, exercise in
                        let completed = (plan.completedPracticeIDs ?? []).contains(exercise.id)
                        HStack(alignment: .top, spacing: 12) {
                            Button {
                                var ids = plan.completedPracticeIDs ?? []
                                if completed { ids.remove(exercise.id) } else { ids.insert(exercise.id) }
                                plan.completedPracticeIDs = ids
                            } label: { Image(systemName: completed ? "checkmark.circle.fill" : "circle").font(.system(size: 23)).foregroundStyle(completed ? Palette.accent : Palette.muted.opacity(0.45)) }.buttonStyle(.plain)
                            VStack(alignment: .leading, spacing: 6) {
                                HStack { Tag(text: offset == 0 ? "本次只练这个" : "以后再练", tint: offset == 0 ? Palette.accent : Palette.muted); Text(exercise.title).font(.system(size: 14, weight: .semibold)); Spacer(); Text("\(exercise.minutes) 分钟").font(.system(size: 11)).foregroundStyle(Palette.muted) }
                                Text(exercise.instruction).font(.system(size: 12)).foregroundStyle(Palette.ink.opacity(0.68)).lineSpacing(3).lineLimit(3)
                            }
                        }.padding(14).background(Palette.mint.opacity(offset == 0 ? 0.65 : 0.24), in: RoundedRectangle(cornerRadius: 11))
                    }
                } else if section == "素材事实" {
                    fieldTitle("亲眼看到、亲自做过的事实")
                    Text("AI 只能根据这里的事实写稿，不会补造现场经历。").font(.system(size: 12)).foregroundStyle(Palette.muted)
                    TextEditor(text: $plan.notes).font(.system(size: 15)).frame(minHeight: 240).scrollContentBackground(.hidden).padding(12).background(Palette.background, in: RoundedRectangle(cornerRadius: 11))
                    HStack { Label("已关联 \(store.data.materials.filter { $0.planID == plan.id }.count) 份素材", systemImage: "photo.on.rectangle"); Spacer(); Text("请在素材库继续添加").foregroundStyle(Palette.muted) }.font(.system(size: 12))
                } else if section == "行程安排" {
                    ItineraryEditor(planID: plan.id)
                } else {
                    HStack {
                        Picker("阶段", selection: $plan.stage) { ForEach(["待选", "待准备", "拍摄中", "已发布", "已复盘"], id: \.self) { Text($0) } }.frame(maxWidth: 210)
                        Label("形式：\(plan.format)", systemImage: plan.formatConfirmed == true ? "checkmark.circle.fill" : "exclamationmark.circle")
                            .font(.system(size: 12, weight: .medium)).foregroundStyle(plan.formatConfirmed == true ? Palette.accent : .orange)
                        Text("请在“大纲与脚本”阶段确认或更改").font(.system(size: 10)).foregroundStyle(Palette.muted)
                    }
                    TextField("活动 / 计划日期，例如 2026-11-12", text: $plan.targetDate).textFieldStyle(.roundedBorder)
                    Text("首页月历使用这个日期；作品发布时间会作为另一条“发布”记录单独显示。支持 2026-11-12 或 2026.11.12。")
                        .font(.system(size: 10)).foregroundStyle(Palette.muted)
                    TextField("内容标签，用顿号分隔", text: Binding(get: { plan.tags ?? "" }, set: { plan.tags = $0 })).textFieldStyle(.roundedBorder)
                    if ["已发布", "已复盘"].contains(plan.stage) { TextField("发布时间，例如 2026-11-25 20:30", text: Binding(get: { plan.publishedAt ?? "" }, set: { plan.publishedAt = $0 })).textFieldStyle(.roundedBorder) }
                    if let summary = plan.reviewSummary, !summary.isEmpty {
                        fieldTitle("最近一次作品复盘")
                        Text(summary).font(.system(size: 12)).foregroundStyle(Palette.ink.opacity(0.72)).lineSpacing(4).padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Palette.mint.opacity(0.4), in: RoundedRectangle(cornerRadius: 10))
                    }
                    HStack { Button("导出计划") { export() }; Spacer(); Button("删除计划", role: .destructive, action: onDelete) }
                }
            }.frame(maxWidth: .infinity, alignment: .leading).paper()
        }
        .onChange(of: plan.stage) { _, newValue in
            if ["已发布", "已复盘"].contains(newValue), (plan.publishedAt ?? "").isEmpty {
                let formatter = DateFormatter(); formatter.dateFormat = "yyyy-MM-dd HH:mm"; formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
                plan.publishedAt = formatter.string(from: Date())
            }
            if newValue == "已发布" { plan.productionStage = "上传发布" }
            if newValue == "已复盘" { plan.productionStage = "数据复盘" }
        }
    }
    private func fieldTitle(_ title: String) -> some View { Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Palette.accent) }
    private func export() {
        let panel = NSSavePanel(); panel.nameFieldStringValue = "内容计划.txt"; panel.allowedContentTypes = [.plainText]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let text = "\(plan.title)\n日期：\(plan.targetDate)\n制作阶段：\(plan.productionStage ?? "选题构思")\n状态：\(plan.stage)\n形式：\(plan.format)\n标签：\(plan.tags ?? "")\n发布时间：\(plan.publishedAt ?? "")\n\n选题问题\n\(plan.angle)\n\n大纲\n\(plan.outlineDraft ?? "")\n\n口播 / 后期配音稿\n\(plan.voiceoverScript ?? plan.draft)\n\n粗剪方案\n\(plan.roughCutPlan ?? "")\n\n精剪方案\n\(plan.fineCutPlan ?? "")\n\n发布标题\n\(plan.publishTitle ?? "")\n\n发布正文\n\(plan.publishCaption ?? "")\n\n话题标签\n\(plan.publishTags ?? "")\n\n行程安排\n\(plan.itinerary ?? "尚未填写")\n\n拍摄清单\n" + plan.shots.enumerated().map { "\(plan.completedShots.contains($0.offset) ? "☑" : "☐") \($0.element)" }.joined(separator: "\n") + "\n\n真实记录\n\(plan.notes)\n\n复盘\n\(plan.reviewSummary ?? "尚未复盘")"
        do { try text.write(to: url, atomically: true, encoding: .utf8); store.notice = "计划已导出。" } catch { store.error = error.localizedDescription }
    }
}

private struct ProductionWorkflowView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var agent: AgentController
    @Binding var plan: ContentPlan
    private let stages = ["选题构思", "大纲与脚本", "拍摄收集素材", "粗剪串联故事", "精剪与包装", "发布前自检", "上传发布", "数据复盘"]
    private let checks = ["画面与口播内容对应", "所有事实占位符已处理", "隐私与现场拍摄权限已确认", "字幕、音量与节奏已检查", "封面和标题与内容一致"]

    private var current: String { stages.contains(plan.productionStage ?? "") ? plan.productionStage! : "选题构思" }
    private var currentIndex: Int { stages.firstIndex(of: current) ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Vlog 制作流程").font(.system(size: 18, weight: .semibold))
                    Text("一次只推进当前一步，完成后再进入下一步。").font(.system(size: 11)).foregroundStyle(Palette.muted)
                }
                Spacer()
                Tag(text: "第 \(currentIndex + 1)/8 步")
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(Array(stages.enumerated()), id: \.element) { index, stage in
                        Button { move(to: stage) } label: {
                            HStack(spacing: 5) {
                                Text("\(index + 1)").font(.system(size: 9, weight: .bold)).frame(width: 17, height: 17).background(stage == current ? Color.white.opacity(0.24) : Palette.muted.opacity(0.11), in: Circle())
                                Text(stage).lineLimit(1)
                            }.font(.system(size: 10, weight: stage == current ? .semibold : .regular)).foregroundStyle(stage == current ? .white : Palette.ink.opacity(0.7)).padding(.horizontal, 9).padding(.vertical, 8).background(stage == current ? Palette.accent : Palette.background, in: Capsule())
                        }.buttonStyle(.plain)
                    }
                }
            }
            stageEditor
            HStack {
                Button("上一步") { move(to: stages[max(0, currentIndex - 1)]) }.disabled(currentIndex == 0)
                Spacer()
                Button(currentIndex == stages.count - 1 ? "流程已到最后" : "完成当前步，进入下一步") { move(to: stages[min(stages.count - 1, currentIndex + 1)]) }.buttonStyle(.borderedProminent).disabled(currentIndex == stages.count - 1)
            }
        }.padding(18).background(Palette.mint.opacity(0.45), in: RoundedRectangle(cornerRadius: 15))
    }

    @ViewBuilder private var stageEditor: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(current).font(.system(size: 20, weight: .semibold))
            if current == "选题构思" {
                guidance("只保留一个这条内容真正要回答的问题。")
                editor($plan.angle, height: 110, prompt: "例如：这次志愿服务中，哪一个不起眼的动作真正影响了现场协作？")
            } else if current == "大纲与脚本" {
                guidance("先写故事大纲，再写口播或后期配音。两者会独立保存。")
                field("故事大纲")
                editor(optional(\.outlineDraft), height: 110, prompt: "开头问题 → 现场过程 → 转折 → 真实结论")
                field(plan.format == "图文" ? "图文正文草稿" : (plan.format.contains("现场口播") ? "现场口播稿" : "后期配音稿"))
                editor(optional(\.voiceoverScript), height: 170, prompt: "只写声音里要说的内容，不要混入上传时的发布正文。")
                Text("需要 Agent 重新检索、出结构或自评时，可到“Agent 运行”继续调整。").font(.system(size: 10)).foregroundStyle(Palette.muted)
            } else if current == "拍摄收集素材" {
                guidance("按清单收集足以讲清故事的镜头，不要求现场把所有话说完。")
                ForEach(Array(plan.shots.enumerated()), id: \.offset) { index, shot in
                    Toggle(shot, isOn: Binding(get: { plan.completedShots.contains(index) }, set: { if $0 { plan.completedShots.insert(index) } else { plan.completedShots.remove(index) } })).toggleStyle(.checkbox).font(.system(size: 12))
                }
            } else if current == "粗剪串联故事" {
                guidance("只做取舍和排序：先让没有包装的视频也能看懂。")
                editor(optional(\.roughCutPlan), height: 150, prompt: "按时间或因果写：镜头顺序、预计时长、哪句话接哪个画面。")
            } else if current == "精剪与包装" {
                guidance("再处理节奏、字幕、音乐、转场与声音；不要用包装掩盖故事不清。")
                editor(optional(\.fineCutPlan), height: 150, prompt: "记录需要精剪的段落、字幕重点、音量与节奏调整。")
            } else if current == "发布前自检" {
                guidance("先写下成片实际讲了什么，再逐项检查。发布文案会据此生成，而不是照搬口播。")
                editor(optional(\.finalCutSummary), height: 105, prompt: "用 3–5 句话概括最终成片真实内容和没有在视频中展开的补充信息。")
                ForEach(Array(checks.enumerated()), id: \.offset) { index, item in
                    Toggle(item, isOn: Binding(get: { (plan.completedPreflightChecks ?? []).contains(index) }, set: { value in var set = plan.completedPreflightChecks ?? []; if value { set.insert(index) } else { set.remove(index) }; plan.completedPreflightChecks = set })).toggleStyle(.checkbox).font(.system(size: 12))
                }
            } else if current == "上传发布" {
                HStack { guidance("视频、口播稿和发布正文是三份不同内容。正文补充背景与思考，不复述视频。") ; Spacer(); Button(agent.isRunning ? "生成中…" : "生成独立发布包") { agent.generatePublicationPackage(plan.id, store: store) }.buttonStyle(.borderedProminent).disabled(agent.isRunning) }
                field("封面短句")
                TextField("封面只保留一个重点", text: optional(\.coverCopy)).textFieldStyle(.roundedBorder)
                field("发布标题")
                TextField("小红书发布标题", text: optional(\.publishTitle)).textFieldStyle(.roundedBorder)
                field("发布正文（不照搬口播）")
                editor(optional(\.publishCaption), height: 150, prompt: "补充幕后背景、个人反思或视频中未展开的信息。")
                field("话题标签")
                TextField("#学习记录 #真实经历", text: optional(\.publishTags)).textFieldStyle(.roundedBorder)
                field("置顶评论")
                TextField("可选：补充说明或邀请交流", text: optional(\.pinnedComment)).textFieldStyle(.roundedBorder)
                if !["已发布", "已复盘"].contains(plan.stage) {
                    Button("确认已经上传发布") { markPublished() }.buttonStyle(.borderedProminent)
                } else { Label("已记录为发布作品，可以进入数据复盘。", systemImage: "checkmark.circle.fill").foregroundStyle(Palette.accent) }
            } else {
                guidance("发布后上传作品数据截图和小红书 AI 诊断截图，形成时序复盘；不需要手抄每个数值。")
                Label(["已发布", "已复盘"].contains(plan.stage) ? "已具备复盘条件，请从侧栏打开“结果评测”。" : "请先在“上传发布”确认作品已发布。", systemImage: "chart.xyaxis.line")
                    .font(.system(size: 13, weight: .medium)).foregroundStyle(Palette.accent)
            }
        }.padding(16).background(.white.opacity(0.82), in: RoundedRectangle(cornerRadius: 13))
    }

    private func move(to stage: String) {
        plan.productionStage = stage
        if let index = stages.firstIndex(of: stage) {
            if index < 2, !["已发布", "已复盘"].contains(plan.stage) { plan.stage = index == 0 ? "待选" : "待准备" }
            else if index < 6, !["已发布", "已复盘"].contains(plan.stage) { plan.stage = "拍摄中" }
        }
    }
    private func markPublished() {
        plan.stage = "已发布"; plan.productionStage = "上传发布"
        if (plan.publishedAt ?? "").isEmpty { let formatter = DateFormatter(); formatter.dateFormat = "yyyy-MM-dd HH:mm"; formatter.timeZone = TimeZone(identifier: "Asia/Shanghai"); plan.publishedAt = formatter.string(from: Date()) }
    }
    private func optional(_ keyPath: WritableKeyPath<ContentPlan, String?>) -> Binding<String> { Binding(get: { plan[keyPath: keyPath] ?? "" }, set: { plan[keyPath: keyPath] = $0 }) }
    private func editor(_ binding: Binding<String>, height: CGFloat, prompt: String) -> some View {
        ZStack(alignment: .topLeading) {
            if binding.wrappedValue.isEmpty { Text(prompt).font(.system(size: 12)).foregroundStyle(Palette.muted.opacity(0.7)).padding(.horizontal, 15).padding(.vertical, 14) }
            TextEditor(text: binding).font(.system(size: 13)).lineSpacing(4).frame(minHeight: height).scrollContentBackground(.hidden).padding(8)
        }.background(Palette.background, in: RoundedRectangle(cornerRadius: 10))
    }
    private func field(_ text: String) -> some View { Text(text).font(.system(size: 11, weight: .semibold)).foregroundStyle(Palette.accent) }
    private func guidance(_ text: String) -> some View { Text(text).font(.system(size: 11)).foregroundStyle(Palette.ink.opacity(0.66)).lineSpacing(3) }
}

private struct ItineraryEditor: View {
    @EnvironmentObject var store: AppStore
    let planID: UUID
    @StoredState private var draft = ""
    @StoredState private var loaded = false

    var body: some View {
        if let index = store.data.plans.firstIndex(where: { $0.id == planID }) {
            VStack(alignment: .leading, spacing: 14) {
                fieldTitle("活动 / 计划日期")
                TextField("例如 2026-11-12 或 2026.11.12", text: Binding(
                    get: { store.data.plans[index].targetDate },
                    set: { store.data.plans[index].targetDate = $0 }
                )).textFieldStyle(.roundedBorder)
                Text("这是首页月历显示活动或计划的日期；不是你把计划加入系统的时间，也不是作品发布时间。")
                    .font(.system(size: 10)).foregroundStyle(Palette.muted)
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        fieldTitle("当天行程轨迹")
                        Text("按自己的习惯写时间、地点、交通和要完成的事情；不会自动对外发送。")
                            .font(.system(size: 11)).foregroundStyle(Palette.muted)
                    }
                    Spacer()
                    Button("插入模板") {
                        if draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            draft = "日期：\n出发：\n到达与签到：\n主要活动 / 志愿班次：\n可记录的素材节点：\n返程：\n需要提前确认："
                        }
                    }
                }
                TextEditor(text: $draft)
                    .font(.system(size: 15)).lineSpacing(5).frame(minHeight: 300)
                    .scrollContentBackground(.hidden).padding(12)
                    .background(Palette.background, in: RoundedRectangle(cornerRadius: 11))
                Text("行程文字会随输入自动保存；输入过程中不会再把光标移到最后一行。")
                    .font(.system(size: 10)).foregroundStyle(Palette.muted)
            }
            .onAppear {
                guard !loaded else { return }
                draft = store.data.plans[index].itinerary ?? ""
                loaded = true
            }
            .onChange(of: draft) { _, newValue in
                guard loaded, let current = store.data.plans.firstIndex(where: { $0.id == planID }) else { return }
                store.data.plans[current].itinerary = newValue
            }
        }
    }

    private func fieldTitle(_ title: String) -> some View {
        Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Palette.accent)
    }
}

struct ScriptStudioView: View {
    @EnvironmentObject var store: AppStore
    @StoredState private var selected: UUID?
    private let formats = ["图文", "拍摄视频（后期配音）", "拍摄视频（现场口播）"]
    var currentID: UUID? { selected ?? store.data.plans.first?.id }
    var body: some View {
        ScrollView {
        VStack(alignment: .leading, spacing: 18) {
            if store.data.plans.isEmpty {
                EmptyCard(symbol: "waveform.and.mic", title: "先建立一条内容计划", description: "稿件必须绑定真实计划和素材，避免写成空泛文案。")
            } else {
                HStack {
                    Picker("选择内容计划", selection: Binding(get: { currentID }, set: { selected = $0 })) {
                        ForEach(store.data.plans) { Text($0.title).tag(Optional($0.id)) }
                    }.frame(maxWidth: 460)
                    Spacer()
                }
                if let index = store.data.plans.firstIndex(where: { $0.id == currentID }) {
                    VStack(alignment: .leading, spacing: 13) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("第一步：明确这篇用什么形式").font(.system(size: 20, weight: .semibold))
                                Text("选择不会立刻生成。确认后 Agent 才会按照对应结构写第一版。").font(.system(size: 12)).foregroundStyle(Palette.muted)
                            }
                            Spacer()
                            Tag(text: store.data.plans[index].formatConfirmed == true ? "形式已确认" : "等待确认", tint: store.data.plans[index].formatConfirmed == true ? Palette.accent : .orange)
                        }
                        HStack(spacing: 12) {
                            ForEach(formats, id: \.self) { format in formatCard(format, planIndex: index) }
                        }
                    }.padding(20).background(.white, in: RoundedRectangle(cornerRadius: 16))
                    HStack(alignment: .top, spacing: 18) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("当前稿件").font(.system(size: 20, weight: .semibold)); Tag(text: store.data.plans[index].format); Spacer()
                                if !(store.data.plans[index].voiceoverScript ?? store.data.plans[index].draft).isEmpty { Button("复制") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(store.data.plans[index].voiceoverScript ?? store.data.plans[index].draft, forType: .string); store.notice = "稿件已复制。" } }
                            }
                            if (store.data.plans[index].voiceoverScript ?? store.data.plans[index].draft).isEmpty {
                                VStack(spacing: 13) {
                                    Image(systemName: "doc.text.magnifyingglass").font(.system(size: 35, weight: .light)).foregroundStyle(Palette.accent)
                                    Text("还没有生成稿件").font(.system(size: 16, weight: .semibold))
                                    Text("先选形式，再在右侧补充要求并点击确认生成。\nAgent 不会在确认之前提前写稿。")
                                        .font(.system(size: 12)).foregroundStyle(Palette.muted).multilineTextAlignment(.center)
                                }.frame(maxWidth: .infinity, minHeight: 430).background(.white, in: RoundedRectangle(cornerRadius: 14))
                            } else {
                                TextEditor(text: Binding(get: { store.data.plans[index].voiceoverScript ?? store.data.plans[index].draft }, set: { store.data.plans[index].voiceoverScript = $0; store.data.plans[index].draft = $0 })).font(.system(size: 15)).lineSpacing(5).scrollContentBackground(.hidden).padding(15).frame(minHeight: 430).background(.white, in: RoundedRectangle(cornerRadius: 14))
                            }
                        }.frame(maxWidth: .infinity)
                        PlanCoEditor(planID: store.data.plans[index].id).frame(width: 360)
                    }
                }
            }
        }.padding(30)
        }
    }
    private func formatCard(_ format: String, planIndex: Int) -> some View {
        let selected = store.data.plans[planIndex].format == format
        let icon = format == "图文" ? "doc.richtext" : (format.contains("后期") ? "waveform.and.mic" : "person.crop.rectangle")
        let detail = format == "图文" ? "标题、正文分段、配图提示" : (format.contains("后期") ? "先拍画面，回家录旁白" : "面对镜头，当场自然表达")
        return Button {
            if store.data.plans[planIndex].format != format {
                store.data.plans[planIndex].format = format
                store.data.plans[planIndex].formatConfirmed = false
                store.save()
            }
        } label: {
            VStack(alignment: .leading, spacing: 9) {
                HStack { Image(systemName: icon).font(.system(size: 20)); Spacer(); Image(systemName: selected ? "checkmark.circle.fill" : "circle").foregroundStyle(selected ? Palette.accent : Palette.muted.opacity(0.4)) }
                Text(format).font(.system(size: 13, weight: .semibold)).foregroundStyle(Palette.ink)
                Text(detail).font(.system(size: 10)).foregroundStyle(Palette.muted)
            }.padding(14).frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
                .background(selected ? Palette.mint : Palette.background, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? Palette.accent.opacity(0.45) : .clear, lineWidth: 1.5))
        }.buttonStyle(.plain)
    }
}

struct PlanCoEditor: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var agent: AgentController
    let planID: UUID
    @StoredState private var input = ""
    var messages: [ChatEntry] { store.data.messages.filter { $0.planID == planID } }
    var plan: ContentPlan? { store.data.plans.first(where: { $0.id == planID }) }
    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Label(plan?.formatConfirmed == true ? "继续调整稿件" : "生成第一版", systemImage: "sparkles").font(.system(size: 17, weight: .semibold))
                Spacer()
                Text("只回写稿件").font(.system(size: 10, weight: .semibold)).foregroundStyle(Palette.accent)
                if !messages.isEmpty { Button("清空记录") { store.data.messages.removeAll { $0.planID == planID }; store.save() }.font(.system(size: 10)) }
            }
                Text("输入目标后，Agent 会在一次运行中完成记忆检索、官方来源核对、结构、成稿、Rubric 自评、自动改写和排期校验。")
                .font(.system(size: 12)).foregroundStyle(Palette.ink.opacity(0.68)).lineSpacing(4)
            if plan?.formatConfirmed == true, !messages.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(messages.suffix(6))) { message in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(message.role == "user" ? "你" : "拾光").font(.system(size: 9, weight: .semibold)).foregroundStyle(Palette.accent)
                                Text(message.text).font(.system(size: 12)).lineLimit(message.role == "user" ? 4 : 10).textSelection(.enabled)
                            }.padding(10).frame(maxWidth: .infinity, alignment: .leading).background(message.role == "user" ? .white.opacity(0.7) : Palette.background, in: RoundedRectangle(cornerRadius: 9))
                        }
                    }
                }.frame(maxHeight: 250)
            }
            if plan?.formatConfirmed == true {
                HStack(spacing: 7) {
                    ForEach(suggestions, id: \.self) { suggestion in Button(suggestion) { input = suggestion }.buttonStyle(.bordered).controlSize(.small) }
                }
            }
            HStack(alignment: .bottom, spacing: 10) {
                TextField(plan?.formatConfirmed == true ? "输入下一轮改进需求…" : "可选：输入第一版要求…", text: $input, axis: .vertical).lineLimit(2...5).textFieldStyle(.plain).padding(11).background(.white, in: RoundedRectangle(cornerRadius: 10))
                if agent.isRunning { Button("停止") { agent.cancel() } }
                else {
                    Button {
                        let request = input; input = ""
                        agent.runCreatorPipeline(planID, request: request, store: store)
                    } label: { Label("运行完整 Agent 闭环", systemImage: "arrow.triangle.2.circlepath") }.buttonStyle(.borderedProminent)
                }
            }
            if agent.isRunning { HStack { ProgressView().controlSize(.small); Text(agent.status).font(.system(size: 10)).foregroundStyle(Palette.muted) } }
            if !agent.pipelineTrace.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    HStack { Tag(text: agent.pipelineRoute); if let score = agent.pipelineScore { Tag(text: "Rubric \(score)/100", tint: score >= 78 ? Palette.accent : .orange) } }
                    ForEach(agent.pipelineTrace.suffix(6)) { step in
                        HStack(spacing: 7) { Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.accent); Text(step.tool).font(.system(size: 9, weight: .semibold)); Text(step.detail).font(.system(size: 9)).foregroundStyle(Palette.muted).lineLimit(1) }
                    }
                }.padding(10).background(.white.opacity(0.75), in: RoundedRectangle(cornerRadius: 10))
            }
        }.padding(19).background(Palette.mint.opacity(0.8), in: RoundedRectangle(cornerRadius: 14))
    }
    private var suggestions: [String] {
        if plan?.format == "图文" { return ["标题更具体", "更像成长复盘", "减少空话"] }
        if plan?.format == "拍摄视频（现场口播）" { return ["改成 30 秒", "句子更自然", "加入动作提示"] }
        return ["改成 45 秒", "加强问题式开头", "停顿更自然"]
    }
}

struct MaterialsView: View {
    @EnvironmentObject var store: AppStore
    @StoredState private var planID: UUID?
    @StoredState private var importing = false
    @StoredState private var kind = "全部"
    var filtered: [Material] { store.data.materials.filter { (kind == "全部" || $0.kind == kind) && (planID == nil || $0.planID == planID) } }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Picker("关联计划", selection: $planID) { Text("全部 / 暂不关联").tag(nil as UUID?); ForEach(store.data.plans) { Text($0.title).tag(Optional($0.id)) } }.frame(maxWidth: 350)
                    Picker("类型", selection: $kind) { ForEach(["全部", "照片", "视频", "音频", "文档"], id: \.self) { Text($0) } }.frame(width: 140)
                    Spacer()
                    Button { importing = true } label: { Label("导入素材", systemImage: "plus") }.buttonStyle(.borderedProminent)
                }
                HStack(spacing: 17) {
                    Image(systemName: "square.and.arrow.down").font(.system(size: 27, weight: .light)).foregroundStyle(Palette.accent)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("把现场的细节，留在这里").font(.system(size: 15, weight: .medium))
                        Text("照片、视频、音频和文档会复制到项目素材目录。原文件保留，首版仅在本机管理。")
                            .font(.system(size: 11)).foregroundStyle(Palette.muted)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading).paper()
                if filtered.isEmpty { EmptyCard(symbol: "photo.on.rectangle.angled", title: "这里还没有素材", description: "先选择关联计划，再导入文件。无需准备专业设备，现有手机素材就可以开始。") }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), alignment: .top)], spacing: 18) {
                    ForEach(filtered) { material in
                        MaterialCard(material: material)
                    }
                }
            }.padding(30)
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.image, .movie, .audio, .pdf, .plainText], allowsMultipleSelection: true) { result in
            switch result { case .success(let urls): store.importFiles(urls, planID: planID); case .failure(let error): store.error = error.localizedDescription }
        }
    }
}

struct MaterialCard: View {
    @EnvironmentObject var store: AppStore
    let material: Material
    @StoredState private var thumbnail: NSImage?
    @StoredState private var confirmingDelete = false
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10).fill(Palette.background)
                if let thumbnail { Image(nsImage: thumbnail).resizable().scaledToFit().padding(4) }
                else { Image(systemName: material.kind == "视频" ? "video" : material.kind == "音频" ? "waveform" : "doc").font(.system(size: 28, weight: .light)).foregroundStyle(Palette.accent) }
            }.frame(height: 125)
            Text(material.name).font(.system(size: 12, weight: .medium)).lineLimit(2).frame(height: 34, alignment: .topLeading)
            Tag(text: material.kind)
            Text(store.data.plans.first(where: { $0.id == material.planID })?.title ?? "尚未关联计划").font(.system(size: 10)).foregroundStyle(Palette.muted).lineLimit(1)
            if let planID = material.planID, let line = store.storyline(forPlanID: planID) { Tag(text: line.title, tint: Palette.muted) }
            Menu("关联到计划") {
                Button("取消关联") { associate(nil) }
                ForEach(store.data.plans) { plan in Button(plan.title) { associate(plan.id) } }
            }.font(.system(size: 11))
            HStack {
                Button("在 Finder 中查看") { NSWorkspace.shared.activateFileViewerSelecting([store.materialURL(material)]) }.font(.system(size: 11))
                Spacer()
                Button { confirmingDelete = true } label: { Image(systemName: "trash").foregroundStyle(.red.opacity(0.7)) }.buttonStyle(.plain).help("删除素材副本")
            }
        }.padding(14).background(.white, in: RoundedRectangle(cornerRadius: 14))
        .task(id: material.id) {
            if material.kind == "照片", let source = CGImageSourceCreateWithURL(store.materialURL(material) as CFURL, nil), let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 400, kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary) { thumbnail = NSImage(cgImage: image, size: .zero) }
        }
        .alert("删除这份素材副本？", isPresented: $confirmingDelete) {
            Button("取消", role: .cancel) {}
            Button("移到废纸篓", role: .destructive) { store.deleteMaterial(material) }
        } message: { Text("拾光管理的副本会移到废纸篓；你原来位置的文件不会受影响。") }
    }
    private func associate(_ id: UUID?) { if let index = store.data.materials.firstIndex(where: { $0.id == material.id }) { store.data.materials[index].planID = id } }
}

struct GrowthView: View {
    @EnvironmentObject var store: AppStore
    @StoredState private var adding = false
    @StoredState private var deleting: Exercise?
    var completedIDs: Set<UUID> { Set(store.data.plans.flatMap { $0.completedPracticeIDs ?? [] }) }
    var completed: Int { completedIDs.count }
    var attachedIDs: Set<UUID> { Set(store.data.plans.flatMap { $0.practiceIDs ?? [] }) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("练习跟着作品走，不单独追进度。").font(AppFont.title(23, weight: .medium))
                        Text("每条内容计划会自动匹配两项，其中只有一项是“本次主练”。这里是拓展库，不需要清空。")
                            .font(.system(size: 12)).foregroundStyle(Palette.muted)
                        Text("曾完成 \(completed) 项 · 当前有 \(attachedIDs.count) 项被内容计划选中").font(.system(size: 11)).foregroundStyle(Palette.accent)
                    }
                    Spacer(); Image(systemName: "leaf.circle").font(.system(size: 64, weight: .ultraLight)).foregroundStyle(Palette.accent)
                }.padding(27).background(Palette.mint, in: RoundedRectangle(cornerRadius: 18))
                HStack { Text("拓展练习库 · 不构成待办").font(.system(size: 16, weight: .semibold)); Spacer(); Button { adding = true } label: { Label("添加练习", systemImage: "plus") } }
                ForEach(store.data.exercises) { exercise in
                    let completedInPlan = completedIDs.contains(exercise.id)
                    HStack(alignment: .top, spacing: 18) {
                        Image(systemName: completedInPlan ? "checkmark.circle.fill" : "circle").font(.system(size: 25, weight: .light)).foregroundStyle(completedInPlan ? Palette.accent : Palette.muted.opacity(0.4)).help(completedInPlan ? "已在至少一条内容计划中完成" : "请在对应内容计划中标记完成")
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(exercise.title).font(.system(size: 15, weight: .medium)); Tag(text: exercise.skill); if let line = store.storylineTitles(forExerciseID: exercise.id).first { Tag(text: line, tint: Palette.muted) }; Spacer(); Label("\(exercise.minutes) 分钟", systemImage: "clock").font(.system(size: 11)).foregroundStyle(Palette.muted)
                                Button { deleting = exercise } label: { Image(systemName: "trash").foregroundStyle(.red.opacity(0.7)) }.buttonStyle(.plain).help("删除练习")
                            }
                            Text(exercise.instruction).font(.system(size: 12)).foregroundStyle(Palette.muted).lineSpacing(5)
                        }
                    }.paper()
                }
            }.padding(30)
        }.sheet(isPresented: $adding) { ExerciseEditor() }
        .alert("删除这个练习？", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })) {
            Button("取消", role: .cancel) { deleting = nil }
            Button("删除", role: .destructive) { if let deleting { store.deleteExercise(deleting.id) }; self.deleting = nil }
        }
    }
}

struct AgentView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var agent: AgentController
    var openSettings: () -> Void
    @StoredState private var input = ""
    @StoredState private var clearing = false
    var messages: [ChatEntry] { store.data.messages.filter { $0.planID == nil } }
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Circle().fill(agent.connected ? Palette.accent : .orange).frame(width: 7, height: 7)
                Text(agent.connection).font(.system(size: 11)).foregroundStyle(Palette.muted)
                Spacer()
                if !messages.isEmpty { Button("清空对话") { clearing = true } }
                Button("连接设置", action: openSettings)
            }.padding(.horizontal, 30).padding(.vertical, 15)
            Divider().opacity(0.4)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if messages.isEmpty {
                            VStack(alignment: .leading, spacing: 20) {
                                Image(systemName: "sparkles").font(.system(size: 32, weight: .light)).foregroundStyle(Palette.accent)
                                Text("一起把想法，往前推一步。").font(AppFont.title(25, weight: .medium))
                                Text("GPT-5.6 Sol 可以自主搜索公开网页、核对来源，并把合适的活动整理为待核验草案。当前不会读取或上传照片、视频、音频内容。")
                                    .font(.system(size: 13)).foregroundStyle(Palette.muted).lineSpacing(6)
                                ForEach(["追踪未来 3–9 个月北京大型科技展会的志愿者窗口，包括尚未开放招募但值得关注的活动。", "为社恐友好的活动记录安排一个不露脸、不主动采访、回家配音的方案。", "根据我的内容计划，安排一个不超过 60 分钟的制作任务和一个小练习。"], id: \.self) { prompt in
                                    Button { input = prompt } label: { HStack { Text(prompt).multilineTextAlignment(.leading); Spacer(); Image(systemName: "arrow.up.left") }.font(.system(size: 12)).padding(15).background(Palette.background, in: RoundedRectangle(cornerRadius: 10)) }.buttonStyle(.plain)
                                }
                                if !agent.connected { Button("检测 ChatGPT 连接", action: openSettings).buttonStyle(.borderedProminent) }
                            }.frame(maxWidth: .infinity, alignment: .leading).paper()
                        }
                        ForEach(messages) { message in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(message.role == "user" ? "你" : "拾光").font(.system(size: 10, weight: .semibold)).foregroundStyle(Palette.accent)
                                Text(.init(message.text)).font(.system(size: 13)).lineSpacing(6).textSelection(.enabled)
                                if message.role == "assistant" {
                                    HStack {
                                        Button("复制") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(message.text, forType: .string); store.notice = "已复制助手回复。" }
                                        Button("保存为内容草案") {
                                            let plan = ContentPlan(title: "AI 内容草案 · 待整理", format: "图文", formatConfirmed: false, angle: "根据真实经历核对和补充", shots: [], draft: message.text, completedPracticeIDs: [], productionStage: "大纲与脚本", voiceoverScript: message.text, completedPreflightChecks: [])
                                            store.data.plans.insert(plan, at: 0)
                                            store.attachBestExercises(to: plan.id)
                                            store.assignToDefaultStoryline(plan.id)
                                            store.notice = "已保存到内容计划。"
                                        }
                                    }.font(.system(size: 10))
                                }
                            }.padding(20).frame(maxWidth: .infinity, alignment: .leading).background(message.role == "user" ? Palette.mint.opacity(0.5) : .white, in: RoundedRectangle(cornerRadius: 14)).id(message.id)
                        }
                        if agent.isRunning { HStack { ProgressView().controlSize(.small); Text(agent.status).font(.system(size: 12)).foregroundStyle(Palette.muted) }.padding(12).id("running") }
                    }.padding(30)
                }.onChange(of: messages.count) { _, _ in if let id = messages.last?.id { withAnimation { proxy.scrollTo(id, anchor: .bottom) } } }
            }
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .bottom, spacing: 12) {
                    TextField("告诉拾光，你想推进什么…", text: $input, axis: .vertical).lineLimit(2...5).textFieldStyle(.plain).padding(14).background(.white, in: RoundedRectangle(cornerRadius: 12))
                    if agent.isRunning { Button("停止") { agent.cancel() }.controlSize(.large) }
                    else { Button { let text = input; input = ""; agent.send(text, store: store) } label: { Image(systemName: "arrow.up").frame(width: 20, height: 24) }.buttonStyle(.borderedProminent).disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !agent.connected) }
                }
                Text("使用当前 ChatGPT 账号额度 · 网络搜索会发送查询词 · 所有活动草案仍需核实报名状态").font(.system(size: 9)).foregroundStyle(Palette.muted)
            }.padding(.horizontal, 30).padding(.top, 14).padding(.bottom, 24).background(Palette.background)
        }
        .alert("清空 AI 助手对话？", isPresented: $clearing) {
            Button("取消", role: .cancel) {}
            Button("清空", role: .destructive) { store.data.messages.removeAll { $0.planID == nil }; store.save() }
        } message: { Text("内容计划里的专属改进记录会保留。") }
    }
}
