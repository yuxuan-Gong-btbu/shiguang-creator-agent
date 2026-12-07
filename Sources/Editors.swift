import SwiftUI
import AppKit

struct ActivityEditor: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    let activity: Activity?
    @StoredState private var title = ""
    @StoredState private var date = ""
    @StoredState private var location = "北京"
    @StoredState private var category = "科技展会"
    @StoredState private var duration = "待核实"
    @StoredState private var cost = "待核实"
    @StoredState private var source = ""
    @StoredState private var detail = ""
    @StoredState private var status = "待核验"
    @StoredState private var validation = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(activity == nil ? "添加一个值得记录的活动" : "活动详情与编辑").font(.title2.weight(.semibold))
            Form {
                TextField("活动名称", text: $title)
                TextField("日期 / 时间", text: $date)
                TextField("地点", text: $location)
                TextField("类型", text: $category)
                TextField("预计投入", text: $duration)
                TextField("费用", text: $cost)
                TextField("来源链接", text: $source)
                TextField("核验状态", text: $status)
                Text("内容角度 / 报名条件 / 待核实信息").font(.caption).foregroundStyle(.secondary)
                TextEditor(text: $detail).frame(height: 105).border(Color.gray.opacity(0.15))
            }.textFieldStyle(.roundedBorder)
            if !source.isEmpty, let url = URL(string: source), ["https", "http"].contains(url.scheme ?? "") { Link("打开原始来源", destination: url) }
            if !validation.isEmpty { Text(validation).font(.caption).foregroundStyle(.red) }
            HStack { Button("取消") { dismiss() }.keyboardShortcut(.cancelAction); Spacer(); Button("保存活动") { save() }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction) }
        }.padding(30).frame(width: 560).onAppear {
            if let activity {
                title = activity.title; date = activity.date; location = activity.location; category = activity.category
                duration = activity.duration; cost = activity.cost; source = activity.source; detail = activity.detail; status = activity.status
            }
        }
    }
    private func save() {
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { validation = "请填写活动名称。"; return }
        if !source.isEmpty {
            guard let url = URL(string: source), ["http", "https"].contains(url.scheme ?? ""), url.host != nil else { validation = "来源链接需要以 https:// 或 http:// 开头。"; return }
        }
        let result = Activity(id: activity?.id ?? UUID(), title: title, date: date.isEmpty ? "待核实" : date, location: location, category: category, duration: duration, cost: cost, source: source, detail: detail, status: status, saved: activity?.saved ?? false, isExample: activity?.isExample ?? false, matchAssessment: activity?.matchAssessment, costAssessment: activity?.costAssessment, outputAssessment: activity?.outputAssessment, decision: activity?.decision, quietModeCompatible: activity?.quietModeCompatible)
        if let index = store.data.activities.firstIndex(where: { $0.id == result.id }) { store.data.activities[index] = result }
        else { store.data.activities.insert(result, at: 0) }
        if store.save() { dismiss(); store.notice = "活动已保存。" }
    }
}

struct NewPlanView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    var onCreate: (UUID) -> Void
    @StoredState private var title = ""
    @StoredState private var angle = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("开始一篇新内容").font(.title2.weight(.semibold))
            TextField("给计划起一个名字", text: $title).textFieldStyle(.roundedBorder)
            TextField("这次想记录什么、弄清什么？", text: $angle, axis: .vertical).lineLimit(3...5).textFieldStyle(.roundedBorder)
            HStack { Button("取消") { dismiss() }.keyboardShortcut(.cancelAction); Spacer(); Button("创建计划") {
                let plan = ContentPlan(title: title, format: "图文", formatConfirmed: false, angle: angle, shots: ["入口或标识，不拍陌生人正脸", "自己的手部操作或工作物料", "一个展品或职责细节", "离场后补充一条语音或文字备忘"], completedPracticeIDs: [], productionStage: "选题构思", completedPreflightChecks: [])
                store.data.plans.insert(plan, at: 0)
                store.attachBestExercises(to: plan.id)
                store.assignToDefaultStoryline(plan.id)
                if store.save() { onCreate(plan.id); dismiss() }
            }.buttonStyle(.borderedProminent).disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty).keyboardShortcut(.defaultAction) }
        }.padding(30).frame(width: 480)
    }
}

struct ExerciseEditor: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @StoredState private var title = ""
    @StoredState private var skill = "拍摄"
    @StoredState private var minutes = 20
    @StoredState private var instruction = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("添加一个小练习").font(.title2.weight(.semibold))
            Form {
                TextField("练习名称", text: $title)
                Picker("能力", selection: $skill) { ForEach(["拍摄", "剪辑", "录音", "表达", "配音节奏", "其他"], id: \.self) { Text($0) } }
                Stepper("预计 \(minutes) 分钟", value: $minutes, in: 5...120, step: 5)
                TextField("具体怎么练、怎样算完成？", text: $instruction, axis: .vertical).lineLimit(3...6)
            }.textFieldStyle(.roundedBorder)
            HStack { Button("取消") { dismiss() }.keyboardShortcut(.cancelAction); Spacer(); Button("添加练习") {
                store.data.exercises.append(Exercise(title: title, skill: skill, minutes: minutes, instruction: instruction)); if store.save() { dismiss() }
            }.buttonStyle(.borderedProminent).disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty).keyboardShortcut(.defaultAction) }
        }.padding(30).frame(width: 470)
    }
}

struct StorylineEditor: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    let storyline: Storyline?
    @StoredState private var title: String
    @StoredState private var summary: String
    @StoredState private var selectedPlans: Set<UUID>
    init(storyline: Storyline?) {
        self.storyline = storyline
        _title = StoredState(initialValue: storyline?.title ?? "")
        _summary = StoredState(initialValue: storyline?.summary ?? "")
        _selectedPlans = StoredState(initialValue: Set(storyline?.planIDs ?? []))
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 19) {
            Text(storyline == nil ? "建立一条主题主线" : "编辑主题主线").font(.title2.weight(.semibold))
            TextField("例如：AI 展会观察系列", text: $title).textFieldStyle(.roundedBorder)
            TextField("这条主线长期想观察什么？", text: $summary, axis: .vertical).lineLimit(3...5).textFieldStyle(.roundedBorder)
            Text("挂载内容计划").font(.system(size: 12, weight: .semibold)).foregroundStyle(Palette.accent)
            if store.data.plans.isEmpty {
                Text("还没有内容计划，可以先保存空主线。").font(.system(size: 11)).foregroundStyle(.secondary)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(store.data.plans) { plan in
                            Toggle(isOn: Binding(get: { selectedPlans.contains(plan.id) }, set: { if $0 { selectedPlans.insert(plan.id) } else { selectedPlans.remove(plan.id) } })) {
                                VStack(alignment: .leading, spacing: 3) { Text(plan.title).font(.system(size: 12)); Text(plan.stage).font(.system(size: 10)).foregroundStyle(.secondary) }
                            }.toggleStyle(.checkbox)
                        }
                    }
                }.frame(maxHeight: 240)
            }
            HStack {
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("保存主线") {
                    store.upsertStoryline(Storyline(id: storyline?.id ?? UUID(), title: title.trimmingCharacters(in: .whitespacesAndNewlines), summary: summary.trimmingCharacters(in: .whitespacesAndNewlines), planIDs: Array(selectedPlans)))
                    dismiss()
                }.buttonStyle(.borderedProminent).disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty).keyboardShortcut(.defaultAction)
            }
        }.padding(28).frame(width: 540, height: 560)
    }
}

struct QuarterlyTopicEditor: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    let topic: QuarterlyTopic?
    @StoredState private var quarter: String
    @StoredState private var title: String
    @StoredState private var keywords: String
    init(topic: QuarterlyTopic?) {
        self.topic = topic
        _quarter = StoredState(initialValue: topic?.quarter ?? Self.currentQuarter())
        _title = StoredState(initialValue: topic?.title ?? "")
        _keywords = StoredState(initialValue: topic?.keywords ?? "")
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 19) {
            Text(topic == nil ? "添加季度探索方向" : "编辑季度探索方向").font(.title2.weight(.semibold))
            TextField("季度，例如 2027 Q1", text: $quarter).textFieldStyle(.roundedBorder)
            TextField("想探索的方向", text: $title).textFieldStyle(.roundedBorder)
            TextField("给 Agent 的匹配关键词，用顿号分隔", text: $keywords, axis: .vertical).lineLimit(3...5).textFieldStyle(.roundedBorder)
            Text("Agent 搜活动时会优先匹配这些词，但不会因此放宽官方来源和报名状态核验。")
                .font(.system(size: 11)).foregroundStyle(.secondary)
            HStack {
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("保存方向") {
                    store.upsertQuarterlyTopic(QuarterlyTopic(id: topic?.id ?? UUID(), quarter: quarter.trimmingCharacters(in: .whitespacesAndNewlines), title: title.trimmingCharacters(in: .whitespacesAndNewlines), keywords: keywords.trimmingCharacters(in: .whitespacesAndNewlines)))
                    dismiss()
                }.buttonStyle(.borderedProminent).disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty).keyboardShortcut(.defaultAction)
            }
        }.padding(28).frame(width: 510)
    }
    private static func currentQuarter() -> String {
        let calendar = Calendar.current
        let year = calendar.component(.year, from: Date())
        let quarter = (calendar.component(.month, from: Date()) - 1) / 3 + 1
        return "\(year) Q\(quarter)"
    }
}

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var agent: AgentController
    @Environment(\.dismiss) var dismiss
    @StoredState private var connecting = false
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack { Text("偏好与 AI 连接").font(.title2.weight(.semibold)); Spacer(); Button("完成") { store.save(); dismiss() }.keyboardShortcut(.cancelAction) }
            Form {
                Section("创作节奏") {
                    TextField("活动范围", text: $store.data.city)
                    Stepper("线下活动：\(store.data.weeklyActivityDays) 天 / 周", value: $store.data.weeklyActivityDays, in: 0...7)
                    Stepper("自我提升：约 \(store.data.dailyMinutes) 分钟 / 天", value: $store.data.dailyMinutes, in: 15...240, step: 15)
                }
                Section("参考博主与表达方向") {
                    TextField("参考主页 1", text: referenceLink(0))
                    TextField("参考主页 2", text: referenceLink(1))
                    TextField("希望提炼的风格", text: Binding(get: { store.data.creatorStylePreference ?? "" }, set: { store.data.creatorStylePreference = $0 }), axis: .vertical).lineLimit(3...5)
                    Text("参考链接只用于提炼选题、节奏和信息组织方法；口播稿保持原创，不复刻博主原句。")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Section("ChatGPT 连接") {
                    Text("拾光通过 ChatGPT 桌面应用自带的 Codex 调用 GPT-5.6 Sol，使用当前登录账号的可用额度，不需要单独填写 API Key。")
                        .font(.system(size: 12)).foregroundStyle(.secondary)
                    TextField("模型", text: $store.data.model).disabled(true)
                    HStack {
                        Button(connecting ? "检测中…" : "检测并连接") { connecting = true; Task { await agent.connect(store: store); connecting = false } }.disabled(connecting || agent.isRunning)
                        Text(agent.connection).font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                    Text("AI 可以搜索并核对公开网页、整理活动草案和协助内容规划。调用受 ChatGPT 账号权限与额度限制；应用不会保存登录凭据。")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Section("本地数据") {
                    Text("记录和素材保存在项目的 data 文件夹，素材导入采用复制方式。AI 只在发起任务时使用活动、计划备注与练习信息。")
                        .font(.system(size: 12)).foregroundStyle(.secondary)
                    Button("打开数据文件夹") { _ = store.save(); NSWorkspace.shared.open(store.directory) }
                }
            }.formStyle(.grouped)
        }.padding(25).frame(width: 650, height: 660)
    }
    private func referenceLink(_ index: Int) -> Binding<String> {
        Binding(get: {
            let links = store.data.referenceCreatorLinks ?? []
            return links.indices.contains(index) ? links[index] : ""
        }, set: { value in
            var links = store.data.referenceCreatorLinks ?? []
            while links.count <= index { links.append("") }
            links[index] = value
            store.data.referenceCreatorLinks = links
        })
    }
}
