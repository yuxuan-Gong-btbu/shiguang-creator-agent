import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

enum AgentRunStage: String, Codable, CaseIterable {
    case retrieveMemory = "检索账号记忆"
    case retrieveNotes = "检索真实笔记"
    case retrieveMaterials = "检索素材索引"
    case researchSources = "核对官方来源"
    case draft = "生成结构与稿件"
    case evaluate = "按 Rubric 自评"
    case revise = "自动改写"
    case validate = "发布清单校验"
    case schedule = "写入排期"
    case completed = "完成"
    case degraded = "降级完成"
    case failed = "失败"
}

struct AgentTraceStep: Identifiable, Codable, Equatable {
    var id = UUID()
    var stage: AgentRunStage
    var tool: String
    var detail: String
    var attempt: Int
}

enum AgentModelRoute: String, Codable {
    case local = "Apple Foundation Models · 端侧"
    case cloud = "GPT-5.6 Sol · 云端"
    case hybrid = "端侧评分 + 云端检索/长文"
    case offline = "离线规则降级"
}

struct AgentRubricScores: Codable, Equatable {
    var informationDensity: Int
    var hook: Int
    var lowMarketing: Int
    var factuality: Int
    var lengthFit: Int
    var total: Int { informationDensity + hook + lowMarketing + factuality + lengthFit }
}

struct CreatorDraft: Codable, Equatable {
    var topic: String
    var sources: [String]
    var outline: [String]
    var script: String
}

struct AgentPipelineInput {
    var topic: String
    var format: String
    var request: String
    var accountPositioning: String
    var historicalLessons: String
    var notes: String
    var materialIndex: [String]
    var officialSources: [String]
    var targetDate: String
    var needsWebResearch: Bool
}

struct AgentPipelineResult {
    var draft: CreatorDraft
    var scores: AgentRubricScores
    var route: AgentModelRoute
    var trace: [AgentTraceStep]
    var checklist: [String]
    var scheduleDate: String
    var attempts: Int
}

enum AgentCoreError: LocalizedError {
    case invalidStructuredOutput(String)
    case noUsableModel

    var errorDescription: String? {
        switch self {
        case .invalidStructuredOutput(let detail): return "结构化结果未通过校验：\(detail)"
        case .noUsableModel: return "端侧模型与云端模型都不可用。"
        }
    }
}

enum FoundationLocalModel {
    static var availabilityText: String {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available: return "可用"
            case .unavailable(let reason): return "不可用：\(reason)"
            }
        }
        #endif
        return "当前系统不支持"
    }

    static var isAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) { return SystemLanguageModel.default.isAvailable }
        #endif
        return false
    }

    static func rewrite(_ script: String, request: String, notes: String, format: String) async throws -> String {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *), SystemLanguageModel.default.isAvailable {
            let session = LanguageModelSession(instructions: "你是端侧中文文案编辑器。只能使用用户提供的真实笔记，不补造经历；输出仅包含改写后的正文。")
            let prompt = """
            媒体形式：\(format)
            用户要求：\(request.isEmpty ? "提高信息密度、降低营销感" : request)
            真实笔记：\(notes.isEmpty ? "没有真实笔记；保留【待补真实事实】占位符" : notes)
            当前稿件：
            \(script)
            请保留事实边界，用具体短句改写。不要解释过程。
            """
            return try await session.respond(to: prompt).content.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        #endif
        throw AgentCoreError.noUsableModel
    }
}

@MainActor struct CreatorAgentCore {
    typealias CloudGenerator = (_ prompt: String, _ schema: Data) async throws -> Data
    typealias Progress = (AgentTraceStep) -> Void

    let cloudGenerate: CloudGenerator?
    let progress: Progress
    let minimumScore = 78
    let maximumRevisionAttempts = 2

    func run(_ input: AgentPipelineInput) async throws -> AgentPipelineResult {
        var state: AgentRunStage = .retrieveMemory
        var trace: [AgentTraceStep] = []
        var route: AgentModelRoute = .offline
        var draft: CreatorDraft?
        var scores = AgentRubricScores(informationDensity: 0, hook: 0, lowMarketing: 0, factuality: 0, lengthFit: 0)
        var checklist: [String] = []
        var attempts = 0
        var structuralAttempts = 0

        func record(_ stage: AgentRunStage, _ tool: String, _ detail: String, attempt: Int = 0) {
            let step = AgentTraceStep(stage: stage, tool: tool, detail: detail, attempt: attempt)
            trace.append(step); progress(step)
        }

        while true {
            try Task.checkCancellation()
            switch state {
            case .retrieveMemory:
                record(state, "memory.search", "召回账号定位与 \(input.historicalLessons.isEmpty ? 0 : 1) 组历史复盘约束")
                state = .retrieveNotes
            case .retrieveNotes:
                record(state, "notes.search", input.notes.isEmpty ? "未找到真实经历，后续强制保留事实占位符" : "找到 \(input.notes.count) 个字符的真实经历")
                state = .retrieveMaterials
            case .retrieveMaterials:
                record(state, "materials.search", "命中 \(input.materialIndex.count) 条素材元数据；不读取未授权媒体内容")
                state = .researchSources
            case .researchSources:
                if input.needsWebResearch {
                    record(state, "official_sources.search", "仅允许官方来源；已有 \(input.officialSources.count) 条人工绑定链接")
                } else {
                    record(state, "official_sources.search", "本轮无需联网，使用人工绑定的官方来源")
                }
                state = .draft
            case .draft:
                do {
                    if input.needsWebResearch, let cloudGenerate {
                        let data = try await cloudGenerate(cloudPrompt(input), Self.cloudSchemaData())
                        draft = try JSONDecoder().decode(CreatorDraft.self, from: data)
                        route = .cloud
                    } else if FoundationLocalModel.isAvailable {
                        let seed = Self.offlineDraft(input)
                        let script = try await FoundationLocalModel.rewrite(seed.script, request: input.request, notes: input.notes, format: input.format)
                        draft = CreatorDraft(topic: seed.topic, sources: input.officialSources, outline: seed.outline, script: script)
                        route = .local
                    } else {
                        draft = Self.offlineDraft(input)
                        route = .offline
                    }
                    try Self.validate(draft!, requiresSources: input.needsWebResearch)
                    record(state, route.rawValue, "生成结果通过 JSON Schema 解码与语义校验", attempt: structuralAttempts)
                    state = .evaluate
                } catch {
                    structuralAttempts += 1
                    record(state, "schema.validate", "第 \(structuralAttempts) 次结构校验失败：\(error.localizedDescription)", attempt: structuralAttempts)
                    if structuralAttempts <= 2, input.needsWebResearch, cloudGenerate != nil { continue }
                    draft = Self.offlineDraft(input)
                    route = .offline
                    try Self.validate(draft!, requiresSources: false)
                    state = .evaluate
                }
            case .evaluate:
                guard let current = draft else { throw AgentCoreError.noUsableModel }
                scores = Self.score(current.script, notes: input.notes, format: input.format)
                record(state, "rubric.evaluate", "信息密度 \(scores.informationDensity)/20 · 钩子 \(scores.hook)/20 · 低营销感 \(scores.lowMarketing)/20 · 事实保真 \(scores.factuality)/20 · 长度 \(scores.lengthFit)/20；总分 \(scores.total)", attempt: attempts)
                state = scores.total >= minimumScore || attempts >= maximumRevisionAttempts ? .validate : .revise
            case .revise:
                guard var current = draft else { throw AgentCoreError.noUsableModel }
                attempts += 1
                do {
                    current.script = try await FoundationLocalModel.rewrite(current.script, request: revisionRequest(scores, userRequest: input.request), notes: input.notes, format: input.format)
                    route = route == .cloud ? .hybrid : .local
                    record(state, "local.rewrite", "端侧模型根据低分项完成第 \(attempts) 次自动改写", attempt: attempts)
                } catch {
                    current.script = Self.ruleBasedRevision(current.script, notes: input.notes)
                    if route != .cloud { route = .offline }
                    record(state, "offline.rewrite", "端侧模型不可用，使用可解释规则完成第 \(attempts) 次降级改写", attempt: attempts)
                }
                draft = current
                state = .evaluate
            case .validate:
                guard let current = draft else { throw AgentCoreError.noUsableModel }
                checklist = Self.publishChecklist(current, input: input)
                record(state, "publish_checklist.validate", checklist.joined(separator: "；"), attempt: attempts)
                state = .schedule
            case .schedule:
                let date = input.targetDate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "待用户确认" : input.targetDate
                record(state, "calendar.schedule", "排期：\(date)；仅写入本地工作区，不自动发布")
                state = route == .offline ? .degraded : .completed
            case .completed, .degraded:
                guard let finalDraft = draft else { throw AgentCoreError.noUsableModel }
                record(state, "agent.finish", state == .completed ? "闭环完成" : "离线降级闭环完成")
                return AgentPipelineResult(draft: finalDraft, scores: scores, route: route, trace: trace, checklist: checklist, scheduleDate: input.targetDate, attempts: attempts)
            case .failed:
                throw AgentCoreError.noUsableModel
            }
        }
    }

    static func validate(_ draft: CreatorDraft, requiresSources: Bool) throws {
        guard !draft.topic.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw AgentCoreError.invalidStructuredOutput("topic 为空") }
        guard draft.outline.count >= 3 && draft.outline.count <= 8 else { throw AgentCoreError.invalidStructuredOutput("outline 必须为 3–8 项") }
        guard draft.script.count >= 80 else { throw AgentCoreError.invalidStructuredOutput("script 少于 80 字") }
        if requiresSources {
            guard !draft.sources.isEmpty, draft.sources.allSatisfy({ URL(string: $0)?.scheme == "https" }) else {
                throw AgentCoreError.invalidStructuredOutput("联网任务必须返回 HTTPS 官方来源")
            }
        }
    }

    static func score(_ script: String, notes: String, format: String) -> AgentRubricScores {
        let normalized = script.replacingOccurrences(of: "\n", with: "")
        let sentences = script.split(whereSeparator: { "。！？!?\n".contains($0) }).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        let concreteMarkers = ["时间", "地点", "现场", "步骤", "数据", "观察", "结果", "限制", "因为", "但是"].filter { script.contains($0) }.count
        let informationDensity = min(20, 8 + min(8, concreteMarkers * 2) + min(4, sentences.count / 3))
        let opening = String(normalized.prefix(70))
        let hook = min(20, (opening.contains("？") || opening.contains("?") ? 12 : 5) + (["为什么", "究竟", "没想到", "真正", "最难"].contains { opening.contains($0) } ? 8 : 2))
        let marketingWords = ["震惊", "绝绝子", "必看", "闭眼入", "天花板", "颠覆", "史上最", "宝子", "冲"]
        let marketingHits = marketingWords.filter { script.localizedCaseInsensitiveContains($0) }.count
        let lowMarketing = max(0, 20 - marketingHits * 5)
        var factuality = notes.isEmpty ? (script.contains("【待补真实事实】") ? 20 : 8) : 20
        if script.contains("采访了") && !notes.contains("采访") { factuality -= 8 }
        if script.contains("所有人") || script.contains("行业都") { factuality -= 4 }
        factuality = max(0, factuality)
        let ideal: ClosedRange<Int> = format == "图文" ? 180...900 : 160...520
        let lengthFit = ideal.contains(script.count) ? 20 : (script.count < ideal.lowerBound ? max(5, 20 - (ideal.lowerBound - script.count) / 15) : max(5, 20 - (script.count - ideal.upperBound) / 40))
        return AgentRubricScores(informationDensity: informationDensity, hook: hook, lowMarketing: lowMarketing, factuality: factuality, lengthFit: lengthFit)
    }

    static func cloudSchemaData() throws -> Data {
        let string: [String: Any] = ["type": "string"]
        let schema: [String: Any] = [
            "$schema": "http://json-schema.org/draft-07/schema#",
            "type": "object", "additionalProperties": false,
            "properties": [
                "topic": string,
                "sources": ["type": "array", "minItems": 1, "maxItems": 5, "items": string],
                "outline": ["type": "array", "minItems": 3, "maxItems": 8, "items": string],
                "script": string
            ],
            "required": ["topic", "sources", "outline", "script"]
        ]
        return try JSONSerialization.data(withJSONObject: schema, options: [.prettyPrinted, .sortedKeys])
    }

    static func offlineDraft(_ input: AgentPipelineInput) -> CreatorDraft {
        let facts = input.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let factBlock = facts.isEmpty ? "【待补真实事实】" : facts
        let script = """
        \(input.topic)真正值得回答的问题是什么？

        我先不急着下结论，而是把能确认的内容拆成三步：第一，记录当时的时间、地点和任务；第二，只保留亲眼看到或亲手完成的细节；第三，区分事实、感受和仍未验证的问题。

        目前可以确认的是：\(factBlock)

        这条内容不会证明整个行业都如此，它只记录一次具体经历。下一步，我会继续核对官方来源和自己的素材，再决定哪些结论可以留下。
        """
        return CreatorDraft(topic: input.topic, sources: input.officialSources, outline: ["用一个真实问题开场", "按时间和步骤呈现现场事实", "说明限制与尚未确认的部分", "给出下一步验证计划"], script: script)
    }

    static func ruleBasedRevision(_ script: String, notes: String) -> String {
        var result = script
        for word in ["震惊", "绝绝子", "必看", "闭眼入", "天花板", "颠覆"] { result = result.replacingOccurrences(of: word, with: "") }
        if !result.prefix(70).contains("？") && !result.prefix(70).contains("?") { result = "这件事真正值得回答的问题是什么？\n\n" + result }
        if notes.isEmpty && !result.contains("【待补真实事实】") { result += "\n\n【待补真实事实：仅填写亲眼看到或亲手完成的内容】" }
        return result
    }

    static func publishChecklist(_ draft: CreatorDraft, input: AgentPipelineInput) -> [String] {
        var result = [draft.sources.isEmpty ? "来源：未绑定官方链接" : "来源：已绑定 \(draft.sources.count) 条", input.notes.isEmpty ? "事实：发布前必须补充真实经历" : "事实：已注入真实笔记", draft.script.contains("【") ? "占位符：发布前仍需处理" : "占位符：已清理"]
        result.append(input.format.contains("视频") ? "形式：检查画面与旁白能否对应" : "形式：检查段落与配图能否对应")
        return result
    }

    private func cloudPrompt(_ input: AgentPipelineInput) -> String {
        """
        你正在执行创作者 Agent 状态机中的“官方来源检索 + 结构 + 长稿”步骤。只返回符合 JSON schema 的对象。
        主题：\(input.topic)
        媒体形式：\(input.format)
        用户要求：\(input.request)

        memory.search 召回的账号定位：
        \(input.accountPositioning)
        历史复盘约束：
        \(input.historicalLessons.isEmpty ? "暂无" : input.historicalLessons)
        notes.search 召回的真实笔记：
        \(input.notes.isEmpty ? "暂无；必须使用【待补真实事实】占位符" : input.notes)
        materials.search 召回的素材元数据：
        \(input.materialIndex.isEmpty ? "暂无" : input.materialIndex.joined(separator: "；"))
        人工绑定的官方来源：
        \(input.officialSources.isEmpty ? "暂无，请只搜索主办方、机构或活动官方页面" : input.officialSources.joined(separator: "\n"))

        要求：sources 只能放 HTTPS 官方来源；不得把搜索摘要当事实；不得编造用户经历；outline 为 3–8 项；script 至少 80 字，降低营销感并写清事实边界。
        """
    }

    private func revisionRequest(_ scores: AgentRubricScores, userRequest: String) -> String {
        var needs: [String] = []
        if scores.informationDensity < 16 { needs.append("增加具体事实与信息推进") }
        if scores.hook < 16 { needs.append("前 70 字改为明确问题或矛盾") }
        if scores.lowMarketing < 18 { needs.append("删除营销化词语") }
        if scores.factuality < 18 { needs.append("收紧事实边界并保留占位符") }
        if scores.lengthFit < 18 { needs.append("调整到适合媒体形式的长度") }
        if !userRequest.isEmpty { needs.append(userRequest) }
        return needs.joined(separator: "；")
    }
}
