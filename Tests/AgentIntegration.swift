import Foundation

@main struct AgentIntegration {
    @MainActor static func main() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("shiguang-gpt-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = AppStore(directory: directory)
        let plan = ContentPlan(title: "旧标题", angle: "旧角度", shots: ["旧镜头"], notes: "真实备注不得改动", draft: "旧稿")
        store.data.plans.append(plan)
        let response = GPTResponse(
            reply: "已找到一个候选，报名状态仍需核验。",
            activities: [
                GPTActivity(title: "GPT 协议测试活动", date: "待核实", location: "北京", category: "AI 活动", duration: "3 小时", cost: "免费", source: "https://example.org/test-only", detail: "仅用于结构化结果测试。", participationStatus: "志愿窗口尚未开放", applicationWindow: "待公布", lowPressurePlan: "优先选择签到或物料岗位，不采访，回家配音。", matchAssessment: "与 AI 展会观察主线高度一致。", costAssessment: "半天，地铁可达，免费，报名门槛低。", outputAssessment: "可拍展品细节，适合 45 秒短视频；需核实展台拍摄规则。", decision: "首选", quietModeCompatible: true),
                GPTActivity(title: "缺少安全来源", date: "待核实", location: "线上", category: "线上活动", duration: "待核实", cost: "待核实", source: "http://example.org/unsafe", detail: "此项不得保存。", participationStatus: "普通参会", applicationWindow: "待核实", lowPressurePlan: "线上旁听。", matchAssessment: "一般", costAssessment: "待核实", outputAssessment: "待核实", decision: "备选", quietModeCompatible: true)
            ],
            planUpdates: [GPTPlanUpdate(planID: plan.id.uuidString, title: "新的原创标题", format: "短视频", stage: "拍摄中", targetDate: "周日", angle: "问题—验证—结论", shots: ["入口", "手部操作"], draft: "0–3 秒：问题 / 事实 // 结论", exerciseTitle: "测试节奏练习", exerciseSkill: "配音节奏", exerciseMinutes: 15, exerciseInstruction: "录三遍并比较停顿。")],
            reviews: []
        )
        let data = try! JSONEncoder().encode(response)
        let first = try! AgentController.processResponse(data, store: store)
        precondition(first.saved == 1 && first.updated == 1 && first.reply.contains("报名状态"))
        precondition(store.data.activities.contains { $0.title == "GPT 协议测试活动" && $0.status == "志愿窗口尚未开放 · GPT 待核验" && $0.detail.contains("不采访") })
        precondition(store.data.activities.contains { $0.title == "GPT 协议测试活动" && $0.decision == "首选" && $0.matchAssessment?.contains("高度一致") == true })
        precondition(store.data.plans.first(where: { $0.id == plan.id })?.format == "拍摄视频（后期配音）")
        precondition(store.data.plans.first(where: { $0.id == plan.id })?.notes == "真实备注不得改动")
        precondition(store.data.exercises.contains { $0.title == "测试节奏练习" })
        precondition(store.data.plans.first(where: { $0.id == plan.id })?.practiceIDs?.first == store.data.exercises.first(where: { $0.title == "测试节奏练习" })?.id)
        let scriptResponse = GPTResponse(reply: "稿件已润色。", activities: [], planUpdates: [GPTPlanUpdate(planID: plan.id.uuidString, title: "不得改成这个标题", format: "图文", stage: "已发布", targetDate: "不得修改", angle: "不得修改角度", shots: ["不得修改镜头"], draft: "这是口播工作室生成的新稿。", exerciseTitle: "30 秒自然停连", exerciseSkill: "其他", exerciseMinutes: 12, exerciseInstruction: "录两遍，对比停顿是否自然。")], reviews: [])
        let scripted = try! AgentController.processScriptResponse(try! JSONEncoder().encode(scriptResponse), store: store)
        precondition(scripted.updated == 1)
        precondition(store.data.plans.first(where: { $0.id == plan.id })?.title == "新的原创标题", "口播工作室不得修改计划标题")
        precondition(store.data.plans.first(where: { $0.id == plan.id })?.stage == "拍摄中", "口播工作室不得修改计划阶段")
        precondition(store.data.plans.first(where: { $0.id == plan.id })?.format == "拍摄视频（后期配音）", "重复生成不得改变用户确认的媒体形式")
        precondition(store.data.plans.first(where: { $0.id == plan.id })?.draft.contains("口播工作室") == true)
        let second = try! AgentController.processResponse(data, store: store)
        precondition(second.saved == 0, "相同来源不得重复保存")
        let rejected = GPTResponse(reply: "该活动不适合静默纪实。", activities: [GPTActivity(title: "必须采访的活动", date: "2027-01-02", location: "北京", category: "志愿服务", duration: "一天", cost: "免费", source: "https://example.org/rejected", detail: "岗位必须采访嘉宾。", participationStatus: "志愿招募中", applicationWindow: "开放中", lowPressurePlan: "无法降低沟通要求。", matchAssessment: "主题匹配", costAssessment: "一天", outputAssessment: "必须采访，且不得拍摄。", decision: "备选", quietModeCompatible: false)], planUpdates: [], reviews: [])
        let rejectedResult = try! AgentController.processResponse(try! JSONEncoder().encode(rejected), store: store)
        precondition(rejectedResult.saved == 0 && !store.data.activities.contains { $0.title == "必须采访的活动" }, "不兼容静默纪实的活动不得保存")
        if let index = store.data.plans.firstIndex(where: { $0.id == plan.id }) { store.data.plans[index].stage = "已发布" }
        let reviewResponse = GPTResponse(reply: "复盘完成。", activities: [], planUpdates: [], reviews: [GPTReview(planID: plan.id.uuidString, summary: "收藏表现好于互动。", trafficPattern: "前 24 小时起量，之后趋缓。", attribution: "基于现有数据推测，具体问题提升了收藏价值。", nextAction: "下一条继续保留单一具体问题。", constraints: "避免宽泛标题；前 3 秒直接呈现问题。")])
        let reviewed = try! AgentController.processResponse(try! JSONEncoder().encode(reviewResponse), store: store)
        precondition(reviewed.reviewed == 1 && store.data.plans.first(where: { $0.id == plan.id })?.stage == "已复盘")
        precondition(store.context().contains("避免宽泛标题"), "复盘约束应进入 Agent 知识上下文")
        precondition(store.save())
        let reloaded = AppStore(directory: directory)
        precondition(reloaded.data.activities.contains { $0.title == "GPT 协议测试活动" })
        precondition(reloaded.data.referenceCreatorLinks?.isEmpty == true)
        precondition(AgentController.preferredModel == "gpt-5.6-sol")
        precondition(reloaded.data.exercises.contains { $0.title == "不露脸完成 20 秒记录" })
        print("PASS: GPT-5.6 Sol selection, activity tradeoffs, quiet-mode rejection, review write-back, knowledge context, persistence")
    }
}
