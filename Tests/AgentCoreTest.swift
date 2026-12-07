import Foundation

@main struct AgentCoreTest {
    @MainActor static func main() async throws {
        var calls = 0
        let valid = CreatorDraft(
            topic: "AI 展会观察",
            sources: ["https://example.org/official-event"],
            outline: ["问题开场", "现场步骤", "事实限制", "下一步"],
            script: "AI 落地真正难的究竟是什么？我在现场按时间和步骤记录了一次公开演示：先确认地点与任务，再观察操作过程和数据结果。但是这只是一次具体观察，不能证明整个行业都如此。因为目前能确认的只有公开流程和现场限制，所以我保留仍未验证的问题，并把下一步写成可以继续核对的行动。"
        )
        let core = CreatorAgentCore(
            cloudGenerate: { _, _ in
                calls += 1
                if calls == 1 { return Data("{\"topic\":\"broken\"}".utf8) }
                return try JSONEncoder().encode(valid)
            },
            progress: { _ in }
        )
        let input = AgentPipelineInput(
            topic: "AI 展会观察", format: "拍摄视频（后期配音）", request: "减少营销感",
            accountPositioning: "计算机学习成长型创作者", historicalLessons: "开头必须具体",
            notes: "现场记录了公开演示的流程与限制。", materialIndex: ["视频：演示片段.mov"],
            officialSources: ["https://example.org/official-event"], targetDate: "2026-12-01", needsWebResearch: true
        )
        let result = try await core.run(input)
        precondition(calls == 2, "结构化输出无效时必须自动重试")
        precondition(result.trace.contains { $0.tool == "memory.search" })
        precondition(result.trace.contains { $0.tool == "notes.search" })
        precondition(result.trace.contains { $0.tool == "materials.search" })
        precondition(result.trace.contains { $0.tool == "official_sources.search" })
        precondition(result.trace.contains { $0.tool == "publish_checklist.validate" })
        precondition(result.trace.contains { $0.tool == "calendar.schedule" })
        precondition(result.route == .cloud || result.route == .hybrid)
        precondition(result.scores.total >= 70, "Rubric 应输出可解释分数")
        print("PASS: real agent loop, six explicit tools, schema retry, rubric and scheduling")
    }
}
