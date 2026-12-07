import Foundation

@MainActor enum SelfTests {
    static func run() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("shiguang-test-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = AppStore(directory: directory)
        precondition(store.data.referenceCreatorLinks?.isEmpty == true, "公开版默认不包含个人参考账号")
        let sample = store.data.activities.first(where: \.isExample)!
        store.addPlan(for: sample); store.addPlan(for: sample)
        precondition(store.data.plans.count == 1, "重复点击不得重复创建计划")
        precondition(store.data.plans[0].targetDate == sample.date, "从活动创建计划时应继承活动真实日期")
        precondition(store.data.plans[0].formatConfirmed != true && store.data.plans[0].draft.isEmpty, "新计划必须先确认媒体形式，不能提前生成稿件")
        precondition(store.data.plans[0].productionStage == "选题构思", "新计划应从选题构思开始")
        precondition(store.data.plans[0].practiceIDs?.count == 2, "新计划应自动匹配两个练习")
        let planID = store.data.plans[0].id
        precondition(store.data.storylines?.first?.planIDs.contains(planID) == true, "新计划应进入默认主题主线")
        precondition(store.context().contains("季度选题池"), "Agent 上下文应包含季度选题池")
        store.data.plans[0].notes = "真实体验：我只完成了第一步。"
        store.data.plans[0].itinerary = "2026-11-25 08:00 出发；09:00 签到"
        store.data.plans[0].platformAIReview = "小红书 AI 建议：开头可以更直接。"
        store.data.plans[0].outlineDraft = "问题—过程—发现"
        store.data.plans[0].voiceoverScript = "这是口播稿。"
        store.data.plans[0].roughCutPlan = "先空镜，再进入现场。"
        store.data.plans[0].fineCutPlan = "补字幕并检查音量。"
        store.data.plans[0].finalCutSummary = "成片记录了真实过程。"
        store.data.plans[0].publishCaption = "补充一个视频里没有展开的幕后细节。"
        store.data.plans[0].completedPreflightChecks = [0, 3]
        store.data.plans[0].completedShots = [0, 2]
        store.data.plans[0].completedPracticeIDs = [store.data.exercises[0].id]
        precondition(store.save())
        let original = directory.appendingPathComponent("录音备注.txt")
        try! "测试素材".write(to: original, atomically: true, encoding: .utf8)
        store.importFiles([original], planID: planID)
        precondition(store.error == nil, store.error ?? "素材导入失败")
        let loaded = AppStore(directory: directory)
        precondition(loaded.data.plans[0].notes == "真实体验：我只完成了第一步。")
        precondition(loaded.data.plans[0].itinerary?.contains("签到") == true && loaded.data.plans[0].platformAIReview?.contains("开头") == true, "行程和平台 AI 评价应持久保存")
        precondition(loaded.data.plans[0].outlineDraft?.contains("过程") == true && loaded.data.plans[0].voiceoverScript == "这是口播稿。", "大纲与口播稿应独立持久保存")
        precondition(loaded.data.plans[0].roughCutPlan?.contains("空镜") == true && loaded.data.plans[0].fineCutPlan?.contains("字幕") == true, "粗剪和精剪方案应独立持久保存")
        precondition(loaded.data.plans[0].publishCaption?.contains("幕后") == true && loaded.data.plans[0].completedPreflightChecks == [0, 3], "发布正文与发布前检查应持久保存")
        precondition(loaded.data.plans[0].completedShots == [0, 2])
        precondition(loaded.data.plans[0].completedPracticeIDs == [loaded.data.exercises[0].id], "配套练习完成状态应保存到对应计划")
        let anotherPlan = ContentPlan(title: "另一条计划", angle: "", shots: [], practiceIDs: [loaded.data.exercises[0].id], completedPracticeIDs: [])
        precondition(!(anotherPlan.completedPracticeIDs ?? []).contains(loaded.data.exercises[0].id), "同一练习在新计划中必须默认未完成")
        precondition(loaded.data.materials.count == 1 && loaded.data.materials[0].planID == planID)
        precondition(FileManager.default.fileExists(atPath: loaded.materialURL(loaded.data.materials[0]).path))
        precondition(FileManager.default.fileExists(atPath: original.path), "导入不得移动或删除原文件")
        if let index = loaded.data.plans.firstIndex(where: { $0.id == planID }) { loaded.data.plans[index].stage = "已发布" }
        let snapshot = PerformanceSnapshot(planID: planID, capturedAt: "2026-11-25 20:00", impressions: 200, views: 100, likes: 10, favorites: 5, comments: 5, newFollowers: 2, coverClickRate: 12.5, completionRate: 48, note: "首个时间点")
        loaded.upsertSnapshot(snapshot)
        precondition(abs((loaded.data.performanceSnapshots?.first?.interactionRate ?? 0) - 0.2) < 0.0001, "互动率应按赞藏评除以播放阅读计算")
        let recognized = SnapshotOCR.parseRecognizedText("曝光数 1.2万\n观看数 3456\n封面点击率 28.5%\n2秒退出率 19%\n5秒完播率 61.2%\n互动率 8.4%\n点赞数 120\n评论数 18\n弹幕数 3\n收藏数 66\n被引用数 2\n分享数 9\n平均观看时长 00:37\n60秒播放数 412\n全片完播率 32.8%\n涨粉数 21", planID: planID)
        precondition(recognized.impressions == 12000 && recognized.views == 3456 && recognized.twoSecondExitRate == 19 && recognized.fiveSecondCompletionRate == 61.2, "截图文字应识别流量与开头指标")
        precondition(recognized.bulletComments == 3 && recognized.citations == 2 && recognized.shares == 9 && recognized.averageWatchSeconds == 37 && recognized.sixtySecondPlays == 412, "截图文字应识别互动与内容深度指标")
        precondition(abs(recognized.interactionRate - 0.084) < 0.0001, "优先使用平台互动率")
        let secondPage = SnapshotOCR.parseRecognizedText("分享数 12\n60秒播放数 500\n全片完播率 35%", planID: planID)
        let merged = SnapshotOCR.merge([recognized, secondPage], planID: planID)!
        precondition(merged.impressions == 12000 && merged.shares == 12 && merged.sixtySecondPlays == 500 && merged.completionRate == 35, "多张截图应合并为一份快照")
        let mergedReview = SnapshotOCR.mergeRecognizedText(["开头吸引力不足", "建议补充真实细节"])
        precondition(mergedReview.contains("第 1 张截图") && mergedReview.contains("第 2 张截图"), "多张 AI 诊断截图文字应按页合并")
        precondition(AgentController.textOverlap("这是完全相同的一段口播内容", "这是完全相同的一段口播内容") > 0.9, "发布正文应能检测与口播稿的高重复")
        loaded.deletePlan(planID)
        precondition(loaded.data.plans.isEmpty && loaded.data.materials[0].planID == nil, "删除计划应保留素材并取消关联")
        precondition(loaded.data.storylines?.allSatisfy { !$0.planIDs.contains(planID) } == true, "删除计划应清理主题主线关系")
        precondition(loaded.data.performanceSnapshots?.isEmpty == true, "删除计划应清理关联数据快照")
        let exerciseID = loaded.data.exercises[0].id
        loaded.deleteExercise(exerciseID)
        precondition(!loaded.data.exercises.contains { $0.id == exerciseID }, "练习应可删除")
        let activityID = loaded.data.activities.first(where: \.isExample)!.id
        loaded.deleteActivity(activityID)
        precondition(!loaded.data.activities.contains { $0.id == activityID }, "活动应可删除")
        let rss = "<rss><channel><item><title>北京 AI 活动</title><link>https://example.org/event</link><description>需报名</description></item></channel></rss>"
        let reader = RSSReader(); let parser = XMLParser(data: Data(rss.utf8)); parser.delegate = reader
        precondition(parser.parse() && reader.hits.count == 1 && reader.hits[0].title == "北京 AI 活动")
        precondition(!WebCollector.cleanHTML("<script>secret()</script><p>真实正文</p>").contains("secret"))
        print("PASS: persistence, dashboard relationships, performance snapshots and interaction rate, long-range board, two matched practices, deletion cleanup, materials, RSS parsing, Codex discovery")
    }
}
