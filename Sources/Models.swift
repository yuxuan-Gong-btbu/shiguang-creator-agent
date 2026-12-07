import Foundation
import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct Activity: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var date: String
    var location: String
    var category: String
    var duration: String
    var cost: String
    var source: String
    var detail: String
    var status: String = "待核验"
    var saved = false
    var isExample = false
    var matchAssessment: String?
    var costAssessment: String?
    var outputAssessment: String?
    var decision: String?
    var quietModeCompatible: Bool?
}

struct ContentPlan: Codable, Equatable, Identifiable {
    var id = UUID()
    var activityID: UUID?
    var title: String
    var format = "图文"
    var formatConfirmed: Bool?
    var stage = "待选"
    var targetDate = ""
    var angle: String
    var shots: [String]
    var completedShots: Set<Int> = []
    var notes = ""
    var draft = ""
    var practiceIDs: [UUID]?
    var completedPracticeIDs: Set<UUID>? = nil
    var publishedAt: String?
    var tags: String?
    var reviewSummary: String?
    var reviewConstraints: String?
    var xhsWorkURL: String? = nil
    var platformAIReview: String? = nil
    var itinerary: String? = nil
    var productionStage: String? = nil
    var outlineDraft: String? = nil
    var voiceoverScript: String? = nil
    var roughCutPlan: String? = nil
    var fineCutPlan: String? = nil
    var finalCutSummary: String? = nil
    var coverCopy: String? = nil
    var publishTitle: String? = nil
    var publishCaption: String? = nil
    var publishTags: String? = nil
    var pinnedComment: String? = nil
    var completedPreflightChecks: Set<Int>? = nil
}

struct Material: Codable, Equatable, Identifiable {
    var id = UUID()
    var name: String
    var storedName: String
    var kind: String
    var planID: UUID?
    var importedAt = Date()
}

struct Exercise: Codable, Equatable, Identifiable {
    var id = UUID()
    var title: String
    var skill: String
    var minutes: Int
    var instruction: String
    var done = false
}

struct Storyline: Codable, Equatable, Identifiable {
    var id = UUID()
    var title: String
    var summary: String
    var planIDs: [UUID] = []
}

struct QuarterlyTopic: Codable, Equatable, Identifiable {
    var id = UUID()
    var quarter: String
    var title: String
    var keywords: String
}

struct PerformanceSnapshot: Codable, Equatable, Identifiable {
    var id = UUID()
    var planID: UUID
    var capturedAt: String
    var impressions: Int
    var views: Int
    var likes: Int
    var favorites: Int
    var comments: Int
    var newFollowers: Int
    var coverClickRate: Double
    var completionRate: Double
    var note: String
    var twoSecondExitRate: Double? = nil
    var fiveSecondCompletionRate: Double? = nil
    var bulletComments: Int? = nil
    var citations: Int? = nil
    var shares: Int? = nil
    var averageWatchSeconds: Double? = nil
    var sixtySecondPlays: Int? = nil
    var platformInteractionRate: Double? = nil
    var interactionCount: Int { likes + favorites + comments + (bulletComments ?? 0) + (citations ?? 0) + (shares ?? 0) }
    var interactionRate: Double {
        if let platformInteractionRate { return platformInteractionRate / 100 }
        return views > 0 ? Double(interactionCount) / Double(views) : 0
    }
}

struct ReviewInsight: Codable, Equatable, Identifiable {
    var id = UUID()
    var planID: UUID
    var updatedAt: String
    var summary: String
    var trafficPattern: String
    var attribution: String
    var nextAction: String
    var constraints: String
}

struct ChatEntry: Codable, Equatable, Identifiable {
    var id = UUID()
    var role: String
    var text: String
    var planID: UUID?
}

struct Workspace: Codable, Equatable {
    var activities: [Activity] = []
    var plans: [ContentPlan] = []
    var materials: [Material] = []
    var exercises: [Exercise] = []
    var messages: [ChatEntry] = []
    var storylines: [Storyline]?
    var quarterlyTopics: [QuarterlyTopic]?
    var performanceSnapshots: [PerformanceSnapshot]?
    var reviewInsights: [ReviewInsight]?
    var referenceCreatorLinks: [String]?
    var creatorStylePreference: String?
    var model = "gpt-5.6-sol"
    var weeklyActivityDays = 1
    var dailyMinutes = 120
    var city = "北京为主 · 兼顾线上"

    static var starter: Workspace {
        var data = Workspace()
        data.activities = [
            Activity(title: "AI 展会里的一个真实问题", date: "日期待选择", location: "北京 · 线下", category: "科技展会", duration: "半天起，含往返需另估", cost: "待核实", source: "", detail: "示例卡片：选择一个你真正好奇的演示，记录它能做什么、哪里还有局限。请先添加或收集真实活动。", status: "示例", isExample: true),
            Activity(title: "第一次参与技术志愿服务", date: "日期待选择", location: "北京 · 线下", category: "志愿服务", duration: "班次与培训待核实", cost: "待核实", source: "", detail: "示例卡片：记录具体职责、一次沟通和一个收获。实际服务时长与拍摄条件需向主办方确认。", status: "示例", isExample: true),
            Activity(title: "跟着线上分享动手做一次", date: "日期待选择", location: "线上", category: "线上分享", duration: "建议选 60–90 分钟场次", cost: "待核实", source: "", detail: "示例卡片：留下动手前的问题、尝试过程和真实结果，适合用录屏配合图文记录。", status: "示例", isExample: true)
        ]
        data.exercises = [
            Exercise(title: "拍稳一个 5 秒镜头", skill: "拍摄", minutes: 15, instruction: "用现有手机拍桌上一件物品。双手持机，停稳后开始录制，拍三次并挑出最稳的一次。这次只练稳定。"),
            Exercise(title: "用 3 个镜头讲一件小事", skill: "剪辑", minutes: 25, instruction: "使用自己的远景、中景、特写各一段，按发生顺序排列，删除空白，输出 15 秒片段。先用已有剪辑工具。"),
            Exercise(title: "录清楚 30 秒感受", skill: "录音", minutes: 15, instruction: "在安静房间，用现有手机录下今天一个发现。正常音量，保持距离不变。回听检查是否清晰、是否有明显喷麦。"),
            Exercise(title: "从一段经历提炼一个观点", skill: "表达", minutes: 20, instruction: "写下：我原来以为___，实际观察到___，下次我想验证___。每空一句，不补写没有发生的经历。"),
            Exercise(title: "不露脸完成 20 秒记录", skill: "低压力拍摄", minutes: 20, instruction: "不搭话、不拍陌生人正脸。拍入口或标识、自己的证件或手、一个展品细节、离场后的环境各 5 秒；回家后再录一句旁白。若现场禁止拍摄，只记文字和语音备忘。"),
            Exercise(title: "15 秒问题式开场", skill: "配音节奏", minutes: 20, instruction: "选一个真实问题，录三遍 15 秒开场：前 3 秒抛出矛盾，中间 8 秒补充现场事实，最后 4 秒留下验证目标。只学习强开头、短句和信息递进，不照搬任何博主的原句。"),
            Exercise(title: "用停顿标记练 45 秒配音", skill: "配音节奏", minutes: 25, instruction: "在自己的稿子上用“/”标短停顿、“//”标转折。按“事实—意外—解释—结论”录 45 秒，删除赘词但保留自然呼吸；回听时检查每 8–12 秒是否有一次信息推进。")
        ]
        data.storylines = [Storyline(title: "AI 展会观察系列", summary: "从计算机学生的视角，记录 AI 技术在真实展会、志愿服务和具体产品中的落地与局限。")]
        data.quarterlyTopics = [
            QuarterlyTopic(quarter: "2027 Q1", title: "AI 在真实行业里的落地", keywords: "AI 应用、行业案例、产品演示、真实局限"),
            QuarterlyTopic(quarter: "2027 Q1", title: "大型科技活动志愿者体验", keywords: "志愿招募、会务职责、科技展会、低压力参与")
        ]
        data.performanceSnapshots = []
        data.reviewInsights = []
        data.referenceCreatorLinks = []
        data.creatorStylePreference = "学习成长型创作者：真实经历驱动，明确问题意识，画面干净，后期配音；提炼参考博主的选题、节奏和信息组织方法，但不复刻其原句与个人表达。"
        return data
    }
}

@MainActor final class AppStore: ObservableObject {
    @Published var data: Workspace
    @Published var notice: String?
    @Published var error: String?
    let directory: URL
    private var storageBlocked = false

    init(directory: URL? = nil) {
        if let directory { self.directory = directory }
        else if let path = Bundle.main.object(forInfoDictionaryKey: "WorkspaceDataPath") as? String {
            self.directory = URL(fileURLWithPath: path)
        } else {
            self.directory = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("data")
        }
        let file = self.directory.appendingPathComponent("workspace.json")
        if FileManager.default.fileExists(atPath: file.path) {
            do { data = try JSONDecoder().decode(Workspace.self, from: Data(contentsOf: file)) }
            catch { data = Workspace(); storageBlocked = true; self.error = "本地记录读取失败，已停止写入并保留原文件。\(error.localizedDescription)" }
        } else { data = .starter }
        let newExercises = [
            Exercise(title: "不露脸完成 20 秒记录", skill: "低压力拍摄", minutes: 20, instruction: "不搭话、不拍陌生人正脸。拍入口或标识、自己的证件或手、一个展品细节、离场后的环境各 5 秒；回家后再录一句旁白。若现场禁止拍摄，只记文字和语音备忘。"),
            Exercise(title: "15 秒问题式开场", skill: "配音节奏", minutes: 20, instruction: "选一个真实问题，录三遍 15 秒开场：前 3 秒抛出矛盾，中间 8 秒补充现场事实，最后 4 秒留下验证目标。只学习强开头、短句和信息递进，不照搬任何博主的原句。"),
            Exercise(title: "用停顿标记练 45 秒配音", skill: "配音节奏", minutes: 25, instruction: "在自己的稿子上用“/”标短停顿、“//”标转折。按“事实—意外—解释—结论”录 45 秒，删除赘词但保留自然呼吸；回听时检查每 8–12 秒是否有一次信息推进。")
        ]
        var migrated = false
        if !storageBlocked {
            for index in data.plans.indices {
                let oldFormat = data.plans[index].format
                let normalizedFormat: String
                if oldFormat.contains("现场口播") { normalizedFormat = "拍摄视频（现场口播）" }
                else if oldFormat.contains("视频") { normalizedFormat = "拍摄视频（后期配音）" }
                else { normalizedFormat = "图文" }
                if oldFormat != normalizedFormat { data.plans[index].format = normalizedFormat; migrated = true }
                if data.plans[index].formatConfirmed == nil { data.plans[index].formatConfirmed = false; migrated = true }
            }
            for index in data.plans.indices {
                let current = data.plans[index].stage
                let normalized: String
                switch current {
                case "待参加": normalized = "待准备"
                case "整理素材", "制作中": normalized = "拍摄中"
                default: normalized = ["待选", "待准备", "拍摄中", "已发布", "已复盘"].contains(current) ? current : "待选"
                }
                if normalized != current { data.plans[index].stage = normalized; migrated = true }
                if ["已发布", "已复盘"].contains(normalized), data.plans[index].publishedAt == nil, !data.plans[index].targetDate.isEmpty {
                    data.plans[index].publishedAt = data.plans[index].targetDate; migrated = true
                }
                if data.plans[index].targetDate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                   let activityID = data.plans[index].activityID,
                   let activity = data.activities.first(where: { $0.id == activityID }),
                   !activity.date.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    data.plans[index].targetDate = activity.date; migrated = true
                }
                if data.plans[index].productionStage == nil {
                    switch normalized {
                    case "待选": data.plans[index].productionStage = "选题构思"
                    case "待准备": data.plans[index].productionStage = "大纲与脚本"
                    case "拍摄中": data.plans[index].productionStage = "拍摄收集素材"
                    case "已发布": data.plans[index].productionStage = "上传发布"
                    case "已复盘": data.plans[index].productionStage = "数据复盘"
                    default: data.plans[index].productionStage = "选题构思"
                    }
                    migrated = true
                }
                if data.plans[index].voiceoverScript == nil, !data.plans[index].draft.isEmpty {
                    data.plans[index].voiceoverScript = data.plans[index].draft
                    migrated = true
                }
                if data.plans[index].completedPreflightChecks == nil {
                    data.plans[index].completedPreflightChecks = []
                    migrated = true
                }
                if data.plans[index].completedPracticeIDs == nil {
                    data.plans[index].completedPracticeIDs = []
                    migrated = true
                }
            }
            for exercise in newExercises where !data.exercises.contains(where: { $0.title == exercise.title }) {
                data.exercises.append(exercise); migrated = true
            }
            for index in data.plans.indices where (data.plans[index].practiceIDs ?? []).isEmpty {
                data.plans[index].practiceIDs = Self.bestExerciseIDs(for: data.plans[index], exercises: data.exercises)
                migrated = true
            }
            if data.storylines == nil {
                let related = data.plans.filter { ($0.title + $0.angle).localizedCaseInsensitiveContains("AI") || ($0.title + $0.angle).contains("展会") || ($0.title + $0.angle).contains("志愿") }.map(\.id)
                data.storylines = [Storyline(title: "AI 展会观察系列", summary: "从计算机学生的视角，记录 AI 技术在真实展会、志愿服务和具体产品中的落地与局限。", planIDs: related.isEmpty ? data.plans.map(\.id) : related)]
                migrated = true
            }
            if data.quarterlyTopics == nil {
                data.quarterlyTopics = [
                    QuarterlyTopic(quarter: "2027 Q1", title: "AI 在真实行业里的落地", keywords: "AI 应用、行业案例、产品演示、真实局限"),
                    QuarterlyTopic(quarter: "2027 Q1", title: "大型科技活动志愿者体验", keywords: "志愿招募、会务职责、科技展会、低压力参与")
                ]
                migrated = true
            }
            if data.performanceSnapshots == nil { data.performanceSnapshots = []; migrated = true }
            if data.reviewInsights == nil { data.reviewInsights = []; migrated = true }
            if data.referenceCreatorLinks == nil {
                data.referenceCreatorLinks = []
                migrated = true
            }
            if data.creatorStylePreference == nil {
                data.creatorStylePreference = "学习成长型创作者：真实经历驱动，明确问题意识，画面干净，后期配音；提炼参考博主的选题、节奏和信息组织方法，但不复刻其原句与个人表达。"
                migrated = true
            }
            if migrated { _ = save() }
        }
    }

    @discardableResult func save() -> Bool {
        guard !storageBlocked else { self.error = "原始记录无法读取，已保护文件不被覆盖。请先备份并修复 data/workspace.json 后重新打开程序。"; return false }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(data).write(to: directory.appendingPathComponent("workspace.json"), options: .atomic)
            return true
        } catch { self.error = "保存失败：\(error.localizedDescription)"; return false }
    }

    func addPlan(for activity: Activity) {
        if data.plans.contains(where: { $0.activityID == activity.id }) {
            notice = "这项活动已有内容计划，可以在「内容计划」继续编辑。"; return
        }
        let plan = ContentPlan(activityID: activity.id,
            title: activity.isExample ? "练习计划 · \(activity.title)" : "在\(activity.title)，寻找一个真实发现",
            format: "图文",
            formatConfirmed: false,
            stage: "待准备",
            targetDate: activity.date,
            angle: "我带着什么问题参加？现场哪件事改变了我的理解？这对同样学计算机的人有什么参考价值？",
            shots: ["入口、场馆标识或活动手册（先确认允许拍摄）", "自己的证件、工作物料或手部操作", "不含可识别陌生人正脸的环境远景", "一个最想了解的展品或工作细节", "离场后录一条语音备忘，回家再配旁白"],
            notes: activity.isExample ? "这是基于示例生成的练习计划，尚未关联真实活动。现场不要求搭话或出镜。" : "活动时间：\(activity.date)\n报名状态：\(activity.status)\n现场不要求主动搭话、采访或出镜；拍摄前先确认主办方和志愿岗位规则。无法拍摄时改用文字与离场后的语音备忘。\n制作预算建议：分两次，每次不超过 60 分钟。",
            draft: "", completedPracticeIDs: [], productionStage: "选题构思", completedPreflightChecks: [])
        data.plans.insert(plan, at: 0)
        attachBestExercises(to: plan.id)
        assignToDefaultStoryline(plan.id)
        if save() { notice = "已创建内容计划，包含拍摄清单和写作结构。" }
    }

    func importFiles(_ urls: [URL], planID: UUID?) {
        var count = 0
        var failures: [String] = []
        do { try FileManager.default.createDirectory(at: directory.appendingPathComponent("materials"), withIntermediateDirectories: true) }
        catch { self.error = "素材目录创建失败：\(error.localizedDescription)"; return }
        for url in urls {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                let values = try url.resourceValues(forKeys: [.isRegularFileKey])
                guard values.isRegularFile == true else { failures.append(url.lastPathComponent); continue }
                let type = UTType(filenameExtension: url.pathExtension)
                let kind = type?.conforms(to: .image) == true ? "照片" : type?.conforms(to: .movie) == true ? "视频" : type?.conforms(to: .audio) == true ? "音频" : "文档"
                let name = UUID().uuidString + "_" + url.lastPathComponent
                try FileManager.default.copyItem(at: url, to: directory.appendingPathComponent("materials").appendingPathComponent(name))
                data.materials.insert(Material(name: url.lastPathComponent, storedName: name, kind: kind, planID: planID), at: 0)
                count += 1
            } catch { failures.append("\(url.lastPathComponent)：\(error.localizedDescription)") }
        }
        if save() { notice = "已导入 \(count) 份素材，原文件保留。" }
        if !failures.isEmpty { error = "以下文件未能导入：" + failures.joined(separator: "、") }
    }

    func materialURL(_ material: Material) -> URL {
        directory.appendingPathComponent("materials").appendingPathComponent(material.storedName)
    }

    func attachBestExercises(to planID: UUID, including preferredID: UUID? = nil) {
        guard let index = data.plans.firstIndex(where: { $0.id == planID }) else { return }
        var matches = Self.bestExerciseIDs(for: data.plans[index], exercises: data.exercises)
        if let preferredID { matches.removeAll { $0 == preferredID }; matches.insert(preferredID, at: 0) }
        data.plans[index].practiceIDs = Array(matches.prefix(2))
    }

    func assignToDefaultStoryline(_ planID: UUID) {
        guard var lines = data.storylines, !lines.isEmpty else { return }
        if !lines.contains(where: { $0.planIDs.contains(planID) }) { lines[0].planIDs.append(planID) }
        data.storylines = lines
    }

    func upsertStoryline(_ storyline: Storyline) {
        var lines = data.storylines ?? []
        if let index = lines.firstIndex(where: { $0.id == storyline.id }) { lines[index] = storyline }
        else { lines.insert(storyline, at: 0) }
        data.storylines = lines
        if save() { notice = "主题主线已保存。" }
    }

    func deleteStoryline(_ id: UUID) {
        data.storylines?.removeAll { $0.id == id }
        if save() { notice = "主题主线已删除；内容计划和素材仍保留。" }
    }

    func upsertQuarterlyTopic(_ topic: QuarterlyTopic) {
        var topics = data.quarterlyTopics ?? []
        if let index = topics.firstIndex(where: { $0.id == topic.id }) { topics[index] = topic }
        else { topics.insert(topic, at: 0) }
        data.quarterlyTopics = topics
        if save() { notice = "季度选题已保存，Agent 搜集活动时会优先参考。" }
    }

    func deleteQuarterlyTopic(_ id: UUID) {
        data.quarterlyTopics?.removeAll { $0.id == id }
        if save() { notice = "季度选题已删除。" }
    }

    func upsertSnapshot(_ snapshot: PerformanceSnapshot) {
        guard data.plans.contains(where: { $0.id == snapshot.planID && ["已发布", "已复盘"].contains($0.stage) }) else {
            error = "只有已发布的内容计划可以录入数据。"; return
        }
        var snapshots = data.performanceSnapshots ?? []
        if let index = snapshots.firstIndex(where: { $0.id == snapshot.id }) { snapshots[index] = snapshot }
        else { snapshots.append(snapshot) }
        data.performanceSnapshots = snapshots
        if let index = data.plans.firstIndex(where: { $0.id == snapshot.planID }), data.plans[index].stage == "已复盘" { data.plans[index].stage = "已发布" }
        if save() { notice = "作品数据快照已保存。" }
    }

    func deleteSnapshot(_ id: UUID) {
        data.performanceSnapshots?.removeAll { $0.id == id }
        if save() { notice = "数据快照已删除。" }
    }

    func upsertReviewInsight(_ insight: ReviewInsight) {
        var insights = data.reviewInsights ?? []
        if let index = insights.firstIndex(where: { $0.planID == insight.planID }) { insights[index] = insight }
        else { insights.append(insight) }
        data.reviewInsights = insights
        if let index = data.plans.firstIndex(where: { $0.id == insight.planID }) {
            data.plans[index].reviewSummary = insight.summary + "\n\n" + insight.trafficPattern + "\n\n" + insight.attribution
            data.plans[index].reviewConstraints = insight.constraints
            data.plans[index].stage = "已复盘"
            data.plans[index].productionStage = "数据复盘"
        }
    }

    func storyline(forPlanID planID: UUID) -> Storyline? {
        (data.storylines ?? []).first { $0.planIDs.contains(planID) }
    }

    func storylineTitles(forExerciseID exerciseID: UUID) -> [String] {
        let planIDs = data.plans.filter { ($0.practiceIDs ?? []).contains(exerciseID) }.map(\.id)
        return (data.storylines ?? []).filter { line in line.planIDs.contains(where: { planIDs.contains($0) }) }.map(\.title)
    }

    private static func bestExerciseIDs(for plan: ContentPlan, exercises: [Exercise]) -> [UUID] {
        let content = (plan.title + " " + plan.angle + " " + plan.format).lowercased()
        let scored: [(id: UUID, score: Int, minutes: Int)] = exercises.map { exercise in
            var score = 0
            if plan.format.contains("视频") {
                if exercise.skill.contains("配音") { score += 8 }
                if exercise.skill == "录音" { score += 6 }
                if exercise.skill.contains("拍摄") || exercise.skill == "拍摄" { score += 5 }
            } else {
                if exercise.skill == "表达" { score += 7 }
                if exercise.skill == "拍摄" { score += 5 }
            }
            if content.contains("志愿") || content.contains("展会") || content.contains("现场") {
                if exercise.title.contains("不露脸") || exercise.title.contains("拍稳") { score += 6 }
                if exercise.title.contains("感受") { score += 4 }
            }
            return (id: exercise.id, score: score, minutes: exercise.minutes)
        }
        return scored.sorted { lhs, rhs in
            if lhs.score == rhs.score { return lhs.minutes < rhs.minutes }
            return lhs.score > rhs.score
        }.map { $0.id }
    }

    func deleteActivity(_ id: UUID) {
        data.activities.removeAll { $0.id == id }
        for index in data.plans.indices where data.plans[index].activityID == id { data.plans[index].activityID = nil }
        if save() { notice = "活动已删除；已有内容计划已保留。" }
    }

    func deletePlan(_ id: UUID) {
        data.plans.removeAll { $0.id == id }
        for index in data.materials.indices where data.materials[index].planID == id { data.materials[index].planID = nil }
        if var lines = data.storylines {
            for index in lines.indices { lines[index].planIDs.removeAll { $0 == id } }
            data.storylines = lines
        }
        data.messages.removeAll { $0.planID == id }
        data.performanceSnapshots?.removeAll { $0.planID == id }
        data.reviewInsights?.removeAll { $0.planID == id }
        if save() { notice = "内容计划已删除；关联素材已保留并取消关联。" }
    }

    func deleteExercise(_ id: UUID) {
        data.exercises.removeAll { $0.id == id }
        for index in data.plans.indices { data.plans[index].completedPracticeIDs?.remove(id) }
        let affected = data.plans.filter { ($0.practiceIDs ?? []).contains(id) }.map(\.id)
        for planID in affected { attachBestExercises(to: planID) }
        if save() { notice = "练习已删除。" }
    }

    func deleteMaterial(_ material: Material) {
        let url = materialURL(material)
        do {
            if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.trashItem(at: url, resultingItemURL: nil) }
            data.materials.removeAll { $0.id == material.id }
            if save() { notice = "素材副本已移到废纸篓；原文件不受影响。" }
        } catch { self.error = "素材未能删除：\(error.localizedDescription)" }
    }

    func context() -> String {
        let activities = data.activities.filter { !$0.isExample }.map { "\($0.id): \($0.title)，\($0.date)，\($0.location)，\($0.status)，来源 \($0.source)" }.joined(separator: "\n")
        let plans = data.plans.map { "\($0.title) / \($0.stage) / 计划日期：\($0.targetDate) / 行程：\(($0.itinerary ?? "").prefix(600)) / 真实笔记：\($0.notes.prefix(1500))" }.joined(separator: "\n")
        let exercises = data.exercises.map { exercise in
            let completedPlans = data.plans.filter { ($0.completedPracticeIDs ?? []).contains(exercise.id) }.count
            return "\(exercise.title)，\(exercise.minutes)分钟，已在 \(completedPlans) 条计划中完成"
        }.joined(separator: "\n")
        let topics = (data.quarterlyTopics ?? []).map { "\($0.quarter)：\($0.title)；关键词 \($0.keywords)" }.joined(separator: "\n")
        let lessons = (data.reviewInsights ?? []).map { insight in
            let title = data.plans.first(where: { $0.id == insight.planID })?.title ?? "历史作品"
            return "\(title)：\(insight.nextAction)；后续约束：\(insight.constraints)"
        }.joined(separator: "\n")
        let creatorLinks = (data.referenceCreatorLinks ?? []).joined(separator: "、")
        return "活动地域：\(data.city)。线下活动每周至多\(data.weeklyActivityDays)天，自我提升每天约\(data.dailyMinutes)分钟。制作是否计入尚待明确，暂将制作与练习合并计算，不排满。\n创作风格偏好：\(data.creatorStylePreference ?? "学习成长、真实记录、后期配音")\n参考博主公开链接：\(creatorLinks.isEmpty ? "暂无" : creatorLinks)（只抽象学习选题与表达方法，不复刻具体措辞）\n季度选题池（搜索活动时优先匹配，但不要为匹配而降低来源质量）：\n\(topics.isEmpty ? "暂无" : topics)\n历史复盘知识（后续活动推荐、计划和文案必须参考）：\n\(lessons.isEmpty ? "暂无" : lessons)\n活动：\n\(activities)\n内容计划：\n\(plans)\n练习：\n\(exercises)\n素材仅提供数量：\(data.materials.count)，你尚未读取任何照片、视频或音频内容。"
    }
}
