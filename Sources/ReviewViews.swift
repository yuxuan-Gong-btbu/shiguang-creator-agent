import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct PerformanceReviewView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var agent: AgentController
    @StoredState private var tab = "作品列表"
    @StoredState private var selectedID: UUID?
    @StoredState private var addingForPlan: ContentPlan?
    @StoredState private var editingSnapshot: PerformanceSnapshot?
    @StoredState private var deletingSnapshot: PerformanceSnapshot?
    @StoredState private var screenshotPlan: ContentPlan?
    @StoredState private var importingScreenshot = false
    @StoredState private var ocrDraft: PerformanceSnapshot?
    @StoredState private var queuedScreenshots: [URL] = []
    @StoredState private var queuePlanID: UUID?
    @StoredState private var dropTargeted = false
    @StoredState private var recognizingScreenshots = false
    @StoredState private var aiReviewPlan: ContentPlan?
    @StoredState private var importingAIReviewScreenshot = false
    @StoredState private var queuedAIReviewScreenshots: [URL] = []
    @StoredState private var aiReviewQueuePlanID: UUID?
    @StoredState private var aiReviewDropTargeted = false
    @StoredState private var recognizingAIReview = false

    var publishedPlans: [ContentPlan] { store.data.plans.filter { ["已发布", "已复盘"].contains($0.stage) } }
    var selectedPlan: ContentPlan? { publishedPlans.first(where: { $0.id == (selectedID ?? publishedPlans.first?.id) }) }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Picker("视图", selection: $tab) { Text("作品列表").tag("作品列表"); Text("单作品详情").tag("单作品详情") }.pickerStyle(.segmented).frame(width: 280)
                Spacer()
                Text("支持手动录入或本地识别数据截图 · 不抓取账号后台").font(.system(size: 10)).foregroundStyle(Palette.muted)
            }.padding(.horizontal, 30).padding(.vertical, 14)
            Divider().opacity(0.4)
            if publishedPlans.isEmpty {
                EmptyCard(symbol: "chart.xyaxis.line", title: "还没有可以复盘的作品", description: "先在内容计划中把一篇作品标记为“已发布”，再回来录入数据。")
                    .padding(30)
                Spacer()
            } else if tab == "作品列表" {
                worksList
            } else if let plan = selectedPlan {
                workDetail(plan)
            }
        }
        .sheet(item: $addingForPlan) { plan in SnapshotEditor(plan: plan, snapshot: nil) }
        .sheet(item: $editingSnapshot) { snapshot in
            if let plan = store.data.plans.first(where: { $0.id == snapshot.planID }) { SnapshotEditor(plan: plan, snapshot: snapshot) }
        }
        .sheet(item: $ocrDraft) { snapshot in
            if let plan = store.data.plans.first(where: { $0.id == snapshot.planID }) { SnapshotEditor(plan: plan, snapshot: snapshot, importedFromScreenshot: true) }
        }
        .fileImporter(isPresented: $importingScreenshot, allowedContentTypes: [.image], allowsMultipleSelection: true) { result in
            guard let plan = screenshotPlan else { return }
            switch result {
            case .success(let urls): appendScreenshots(urls, for: plan)
            case .failure(let error): store.error = error.localizedDescription
            }
        }
        .fileImporter(isPresented: $importingAIReviewScreenshot, allowedContentTypes: [.image], allowsMultipleSelection: true) { result in
            guard let plan = aiReviewPlan else { return }
            switch result {
            case .success(let urls): appendAIReviewScreenshots(urls, for: plan)
            case .failure(let error): store.error = error.localizedDescription
            }
        }
        .alert("删除这份数据快照？", isPresented: Binding(get: { deletingSnapshot != nil }, set: { if !$0 { deletingSnapshot = nil } })) {
            Button("取消", role: .cancel) { deletingSnapshot = nil }
            Button("删除", role: .destructive) { if let deletingSnapshot { store.deleteSnapshot(deletingSnapshot.id) }; self.deletingSnapshot = nil }
        } message: { Text("只删除这个时间点，不影响作品计划和其他快照。") }
    }

    private var worksList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("全部已发布作品").font(.system(size: 17, weight: .semibold))
                ForEach(publishedPlans) { plan in
                    let latest = snapshots(for: plan.id).last
                    HStack(spacing: 18) {
                        VStack(alignment: .leading, spacing: 7) {
                            HStack { Tag(text: plan.stage); if let line = store.storyline(forPlanID: plan.id) { Tag(text: line.title, tint: Palette.muted) } }
                            Text(plan.title).font(.system(size: 16, weight: .semibold))
                            Text("发布：\(plan.publishedAt ?? "未填写") · \(plan.format)").font(.system(size: 10)).foregroundStyle(Palette.muted)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        metric("播放/阅读", latest.map { "\($0.views)" } ?? "—")
                        metric("收藏", latest.map { "\($0.favorites)" } ?? "—")
                        metric("互动率", latest.map { percent($0.interactionRate) } ?? "—")
                        VStack(spacing: 7) {
                            Button("添加数据截图") { selectedID = plan.id; tab = "单作品详情"; chooseScreenshot(for: plan) }.buttonStyle(.borderedProminent)
                            Button("手动录入") { addingForPlan = plan }
                            Button("查看复盘") { selectedID = plan.id; tab = "单作品详情" }
                        }
                    }.paper()
                }
            }.padding(30)
        }
    }

    private func workDetail(_ plan: ContentPlan) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Picker("作品", selection: Binding(get: { selectedID ?? publishedPlans.first?.id }, set: { selectedID = $0 })) {
                        ForEach(publishedPlans) { Text($0.title).tag(Optional($0.id)) }
                    }.frame(maxWidth: 390)
                    Spacer()
                    Button { addingForPlan = plan } label: { Label("手动录入", systemImage: "plus") }.buttonStyle(.bordered)
                    Button("导出 CSV") { export(plan) }
                }
                baseInfo(plan)
                screenshotImportPanel(plan)
                platformAIReviewPanel(plan)
                let data = snapshots(for: plan.id)
                if data.isEmpty {
                    EmptyCard(symbol: "chart.line.uptrend.xyaxis", title: "还没有时序数据", description: "录入发布后第一个时间点，之后可继续追加形成增长曲线。")
                } else {
                    TrendChart(snapshots: data).frame(height: 230).paper()
                    snapshotTable(data)
                }
                reviewPanel(plan, snapshots: data)
            }.padding(30)
        }
    }

    private func baseInfo(_ plan: ContentPlan) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text(plan.title).font(AppFont.title(22)); Spacer(); Tag(text: plan.stage) }
            if let line = store.storyline(forPlanID: plan.id) { Label("归属主线：\(line.title)", systemImage: "rectangle.3.group").font(.system(size: 11)).foregroundStyle(Palette.accent) }
            Text(plan.angle).font(.system(size: 12)).foregroundStyle(Palette.muted).lineSpacing(5)
            HStack(spacing: 18) {
                Label(plan.publishedAt ?? "发布时间未填写", systemImage: "calendar")
                Label(plan.format, systemImage: "rectangle.on.rectangle")
                Label(plan.tags?.isEmpty == false ? plan.tags! : "标签未填写", systemImage: "tag")
                Label("素材 \(store.data.materials.filter { $0.planID == plan.id }.count) 份", systemImage: "photo.stack")
            }.font(.system(size: 10)).foregroundStyle(Palette.muted)
            let materials = store.data.materials.filter { $0.planID == plan.id }
            if !materials.isEmpty { Text("素材清单：" + materials.map(\.name).joined(separator: "、")).font(.system(size: 10)).foregroundStyle(Palette.muted).lineLimit(2) }
            if let index = store.data.plans.firstIndex(where: { $0.id == plan.id }) {
                HStack {
                    TextField("粘贴小红书作品链接（用于绑定作品）", text: Binding(get: { store.data.plans[index].xhsWorkURL ?? "" }, set: { store.data.plans[index].xhsWorkURL = $0 }))
                        .textFieldStyle(.roundedBorder)
                    if let address = store.data.plans[index].xhsWorkURL, let url = URL(string: address), ["http", "https"].contains(url.scheme ?? "") { Link("打开作品", destination: url) }
                }
                Text("作品链接可用于绑定和打开原文；曝光、点击率与留存等创作者后台指标请通过数据截图识别。")
                    .font(.system(size: 9)).foregroundStyle(Palette.muted)
            }
        }.paper()
    }

    private func screenshotImportPanel(_ plan: ContentPlan) -> some View {
        let files = queuePlanID == plan.id ? queuedScreenshots : []
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("批量导入数据截图").font(.system(size: 16, weight: .semibold))
                    Text("可以一次拖入多张。全部放好后，再点击开始识别。").font(.system(size: 11)).foregroundStyle(Palette.muted)
                }
                Spacer()
                Button { chooseScreenshot(for: plan) } label: { Label("选择图片", systemImage: "photo.on.rectangle") }
            }
            VStack(spacing: 9) {
                Image(systemName: dropTargeted ? "arrow.down.doc.fill" : "arrow.down.doc").font(.system(size: 28, weight: .light)).foregroundStyle(Palette.accent)
                Text(dropTargeted ? "松开即可加入" : "将小红书数据截图拖到这里").font(.system(size: 13, weight: .semibold))
                Text(files.isEmpty ? "支持 PNG、JPG、HEIC 等图片，可连续拖入" : "已加入 \(files.count) 张，仍可继续拖入")
                    .font(.system(size: 10)).foregroundStyle(Palette.muted)
            }.frame(maxWidth: .infinity, minHeight: 110)
                .background(dropTargeted ? Palette.mint : Palette.background, in: RoundedRectangle(cornerRadius: 13))
                .overlay(RoundedRectangle(cornerRadius: 13).stroke(Palette.accent.opacity(dropTargeted ? 0.55 : 0.18), style: StrokeStyle(lineWidth: 1.5, dash: [6])))
                .dropDestination(for: URL.self) { urls, _ in appendScreenshots(urls, for: plan); return true } isTargeted: { dropTargeted = $0 }
            if !files.isEmpty {
                VStack(spacing: 6) {
                    ForEach(Array(files.enumerated()), id: \.element) { index, url in
                        HStack { Image(systemName: "photo").foregroundStyle(Palette.accent); Text(url.lastPathComponent).font(.system(size: 11)).lineLimit(1); Spacer(); Button { removeQueuedScreenshot(at: index, planID: plan.id) } label: { Image(systemName: "xmark.circle") }.buttonStyle(.plain) }
                    }
                }
                HStack {
                    Button("清空") { queuedScreenshots = []; queuePlanID = plan.id }
                    Spacer()
                    Button {
                        recognizeQueuedScreenshots(for: plan)
                    } label: { Label(recognizingScreenshots ? "识别中…" : "开始识别 \(files.count) 张", systemImage: "viewfinder") }
                        .buttonStyle(.borderedProminent).disabled(recognizingScreenshots)
                }
            }
        }.paper()
    }

    private func platformAIReviewPanel(_ plan: ContentPlan) -> some View {
        let files = aiReviewQueuePlanID == plan.id ? queuedAIReviewScreenshots : []
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Label("识别小红书 AI 诊断截图", systemImage: "text.viewfinder").font(.system(size: 16, weight: .semibold))
                    Text("AI 诊断无法复制时，可连续拖入多张截图；全部放好后再开始识别。").font(.system(size: 11)).foregroundStyle(Palette.muted)
                }
                Spacer()
                Button { chooseAIReviewScreenshots(for: plan) } label: { Label("选择图片", systemImage: "photo.on.rectangle") }
            }
            VStack(spacing: 8) {
                Image(systemName: aiReviewDropTargeted ? "arrow.down.doc.fill" : "arrow.down.doc").font(.system(size: 26, weight: .light)).foregroundStyle(Palette.accent)
                Text(aiReviewDropTargeted ? "松开即可加入" : "将 AI 诊断截图拖到这里").font(.system(size: 13, weight: .semibold))
                Text(files.isEmpty ? "可一次选择或拖入多张" : "已加入 \(files.count) 张，可继续添加").font(.system(size: 10)).foregroundStyle(Palette.muted)
            }.frame(maxWidth: .infinity, minHeight: 96)
                .background(aiReviewDropTargeted ? Palette.mint : Palette.background, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.accent.opacity(aiReviewDropTargeted ? 0.55 : 0.18), style: StrokeStyle(lineWidth: 1.5, dash: [6])))
                .dropDestination(for: URL.self) { urls, _ in appendAIReviewScreenshots(urls, for: plan); return true } isTargeted: { aiReviewDropTargeted = $0 }
            if !files.isEmpty {
                ForEach(Array(files.enumerated()), id: \.element) { index, url in
                    HStack { Image(systemName: "photo").foregroundStyle(Palette.accent); Text(url.lastPathComponent).font(.system(size: 11)).lineLimit(1); Spacer(); Button { removeAIReviewScreenshot(at: index, planID: plan.id) } label: { Image(systemName: "xmark.circle") }.buttonStyle(.plain) }
                }
                HStack {
                    Button("清空") { queuedAIReviewScreenshots = []; aiReviewQueuePlanID = plan.id }
                    Spacer()
                    Button { recognizeAIReviewScreenshots(for: plan) } label: { Label(recognizingAIReview ? "识别中…" : "开始识别 \(files.count) 张", systemImage: "viewfinder") }.buttonStyle(.borderedProminent).disabled(recognizingAIReview)
                }
            }
            if let index = store.data.plans.firstIndex(where: { $0.id == plan.id }) {
                if !(store.data.plans[index].platformAIReview ?? "").isEmpty { Text("识别结果（可修正错字）").font(.system(size: 11, weight: .semibold)).foregroundStyle(Palette.accent) }
                TextEditor(text: Binding(get: { store.data.plans[index].platformAIReview ?? "" }, set: { store.data.plans[index].platformAIReview = $0 }))
                    .font(.system(size: 13)).frame(minHeight: 115).scrollContentBackground(.hidden).padding(10).background(Palette.background, in: RoundedRectangle(cornerRadius: 10))
            }
        }.paper()
    }

    private func snapshotTable(_ data: [PerformanceSnapshot]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("时序数据").font(.system(size: 15, weight: .semibold))
            ScrollView(.horizontal) {
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 10) {
                    GridRow { ForEach(["快照时间", "曝光", "观看", "封面点击率", "2秒退出率", "5秒完播率", "点赞", "评论", "弹幕", "收藏", "被引用", "分享", "互动率", "平均观看时长", "60秒播放", "全片完播率", "涨粉", "操作"], id: \.self) { Text($0).font(.system(size: 10, weight: .semibold)).foregroundStyle(Palette.muted) } }
                    Divider().gridCellColumns(18)
                    ForEach(data) { snapshot in
                        GridRow {
                            Text(snapshot.capturedAt); Text("\(snapshot.impressions)"); Text("\(snapshot.views)"); Text(rateText(snapshot.coverClickRate)); Text(optionalRate(snapshot.twoSecondExitRate)); Text(optionalRate(snapshot.fiveSecondCompletionRate)); Text("\(snapshot.likes)"); Text("\(snapshot.comments)"); Text(optionalInt(snapshot.bulletComments)); Text("\(snapshot.favorites)"); Text(optionalInt(snapshot.citations)); Text(optionalInt(snapshot.shares)); Text(percent(snapshot.interactionRate)); Text(durationText(snapshot.averageWatchSeconds)); Text(optionalInt(snapshot.sixtySecondPlays)); Text(rateText(snapshot.completionRate)); Text("\(snapshot.newFollowers)")
                            HStack { Button("编辑") { editingSnapshot = snapshot }; Button("删除", role: .destructive) { deletingSnapshot = snapshot } }
                        }.font(.system(size: 10))
                    }
                }.padding(4)
            }
        }.paper()
    }

    private func reviewPanel(_ plan: ContentPlan, snapshots: [PerformanceSnapshot]) -> some View {
        let hasPlatformReview = !(plan.platformAIReview ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("AI 复盘", systemImage: "sparkles").font(.system(size: 16, weight: .semibold))
                Spacer()
                if agent.isRunning { Button("停止") { agent.cancel() } }
                else { Button("生成 / 更新复盘") { agent.reviewPlan(plan.id, store: store) }.buttonStyle(.borderedProminent).disabled((snapshots.isEmpty && !hasPlatformReview) || !agent.connected) }
            }
            if agent.isRunning { HStack { ProgressView().controlSize(.small); Text(agent.status).font(.system(size: 10)).foregroundStyle(Palette.muted) } }
            if let review = (store.data.reviewInsights ?? []).first(where: { $0.planID == plan.id }) {
                reviewSection("结论", review.summary)
                reviewSection("流量特征", review.trafficPattern)
                reviewSection("创作归因", review.attribution)
                reviewSection("下一条怎么改", review.nextAction)
                reviewSection("写入后续创作的约束", review.constraints)
                Text("更新于 \(review.updatedAt) · 已同步到内容计划和 Agent 知识库").font(.system(size: 9)).foregroundStyle(Palette.muted)
            } else {
                Text(snapshots.isEmpty && !hasPlatformReview ? "先识别数据截图，或上传小红书 AI 诊断截图。" : (snapshots.isEmpty ? "已有平台 AI 诊断，可以先生成定性复盘；补充数据截图后可升级为数值复盘。" : "已有数据，可以让 Agent 对比同主线历史作品并生成复盘。"))
                    .font(.system(size: 11)).foregroundStyle(Palette.muted)
            }
        }.padding(20).background(Palette.mint.opacity(0.45), in: RoundedRectangle(cornerRadius: 15))
    }

    private func reviewSection(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) { Text(title).font(.system(size: 11, weight: .semibold)).foregroundStyle(Palette.accent); Text(text).font(.system(size: 12)).lineSpacing(4).textSelection(.enabled) }
    }
    private func snapshots(for planID: UUID) -> [PerformanceSnapshot] { (store.data.performanceSnapshots ?? []).filter { $0.planID == planID }.sorted { $0.capturedAt < $1.capturedAt } }
    private func metric(_ title: String, _ value: String) -> some View { VStack(spacing: 4) { Text(value).font(.system(size: 18, weight: .semibold, design: .rounded)); Text(title).font(.system(size: 9)).foregroundStyle(Palette.muted) }.frame(width: 80) }
    private func percent(_ value: Double) -> String { String(format: "%.2f%%", value * 100) }
    private func rateText(_ value: Double) -> String { String(format: "%.2f%%", value) }
    private func optionalRate(_ value: Double?) -> String { value.map(rateText) ?? "—" }
    private func optionalInt(_ value: Int?) -> String { value.map(String.init) ?? "—" }
    private func durationText(_ value: Double?) -> String { value.map { String(format: "%.1f 秒", $0) } ?? "—" }
    private func chooseScreenshot(for plan: ContentPlan) {
        screenshotPlan = plan
        if queuePlanID != plan.id { queuedScreenshots = []; queuePlanID = plan.id }
        importingScreenshot = true
    }
    private func appendScreenshots(_ urls: [URL], for plan: ContentPlan) {
        if queuePlanID != plan.id { queuedScreenshots = []; queuePlanID = plan.id }
        let extensions = Set(["png", "jpg", "jpeg", "heic", "heif", "tif", "tiff", "webp"])
        let existing = Set(queuedScreenshots.map { $0.standardizedFileURL.path })
        let additions = urls.filter { extensions.contains($0.pathExtension.lowercased()) && !existing.contains($0.standardizedFileURL.path) }
        queuedScreenshots.append(contentsOf: additions)
        if additions.isEmpty { store.notice = "没有加入新的图片文件。" }
    }
    private func removeQueuedScreenshot(at index: Int, planID: UUID) {
        guard queuePlanID == planID, queuedScreenshots.indices.contains(index) else { return }
        queuedScreenshots.remove(at: index)
    }
    private func recognizeQueuedScreenshots(for plan: ContentPlan) {
        guard queuePlanID == plan.id, !queuedScreenshots.isEmpty else { return }
        let files = queuedScreenshots
        recognizingScreenshots = true
        Task {
            let snapshots = await Task.detached {
                files.compactMap { try? SnapshotOCR.recognize(url: $0, planID: plan.id).snapshot }
            }.value
            recognizingScreenshots = false
            guard let merged = SnapshotOCR.merge(snapshots, planID: plan.id) else {
                store.error = "这些图片中没有识别到可用文字，请确认截图清晰并包含指标名称与数值。"
                return
            }
            ocrDraft = merged
            queuedScreenshots = []
            queuePlanID = plan.id
            if snapshots.count < files.count { store.notice = "已识别 \(snapshots.count)/\(files.count) 张图片，请核对合并结果。" }
            else { store.notice = "已合并识别 \(files.count) 张截图，请核对后保存。" }
        }
    }

    private func chooseAIReviewScreenshots(for plan: ContentPlan) {
        aiReviewPlan = plan
        if aiReviewQueuePlanID != plan.id { queuedAIReviewScreenshots = []; aiReviewQueuePlanID = plan.id }
        importingAIReviewScreenshot = true
    }
    private func appendAIReviewScreenshots(_ urls: [URL], for plan: ContentPlan) {
        if aiReviewQueuePlanID != plan.id { queuedAIReviewScreenshots = []; aiReviewQueuePlanID = plan.id }
        let extensions = Set(["png", "jpg", "jpeg", "heic", "heif", "tif", "tiff", "webp"])
        let existing = Set(queuedAIReviewScreenshots.map { $0.standardizedFileURL.path })
        let additions = urls.filter { extensions.contains($0.pathExtension.lowercased()) && !existing.contains($0.standardizedFileURL.path) }
        queuedAIReviewScreenshots.append(contentsOf: additions)
        if additions.isEmpty { store.notice = "没有加入新的图片文件。" }
    }
    private func removeAIReviewScreenshot(at index: Int, planID: UUID) {
        guard aiReviewQueuePlanID == planID, queuedAIReviewScreenshots.indices.contains(index) else { return }
        queuedAIReviewScreenshots.remove(at: index)
    }
    private func recognizeAIReviewScreenshots(for plan: ContentPlan) {
        guard aiReviewQueuePlanID == plan.id, !queuedAIReviewScreenshots.isEmpty else { return }
        let files = queuedAIReviewScreenshots
        recognizingAIReview = true
        Task {
            let pages = await Task.detached { files.compactMap { try? SnapshotOCR.recognizeText(url: $0) } }.value
            recognizingAIReview = false
            let merged = SnapshotOCR.mergeRecognizedText(pages)
            guard !merged.isEmpty, let index = store.data.plans.firstIndex(where: { $0.id == plan.id }) else {
                store.error = "这些图片中没有识别到文字，请确认 AI 诊断截图清晰完整。"
                return
            }
            store.data.plans[index].platformAIReview = merged
            queuedAIReviewScreenshots = []
            aiReviewQueuePlanID = plan.id
            store.save()
            store.notice = pages.count < files.count ? "已识别 \(pages.count)/\(files.count) 张 AI 诊断截图，请核对结果。" : "AI 诊断截图已识别并合并，请核对错字。"
        }
    }

    private func export(_ plan: ContentPlan) {
        let panel = NSSavePanel(); panel.nameFieldStringValue = "\(plan.title)-数据.csv"; panel.allowedContentTypes = [.commaSeparatedText]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let header = "快照时间,曝光数,观看数,封面点击率%,2秒退出率%,5秒完播率%,互动率%,点赞数,评论数,弹幕数,收藏数,被引用数,分享数,平均观看时长秒,60秒播放数,全片完播率%,涨粉数,人工备注"
        let rows = snapshots(for: plan.id).map { snapshot in
            let values: [String] = [
                snapshot.capturedAt, String(snapshot.impressions), String(snapshot.views), String(snapshot.coverClickRate),
                snapshot.twoSecondExitRate.map { String($0) } ?? "", snapshot.fiveSecondCompletionRate.map { String($0) } ?? "",
                String(snapshot.interactionRate * 100), String(snapshot.likes), String(snapshot.comments),
                snapshot.bulletComments.map { String($0) } ?? "", String(snapshot.favorites), snapshot.citations.map { String($0) } ?? "",
                snapshot.shares.map { String($0) } ?? "", snapshot.averageWatchSeconds.map { String($0) } ?? "",
                snapshot.sixtySecondPlays.map { String($0) } ?? "", String(snapshot.completionRate), String(snapshot.newFollowers), snapshot.note
            ]
            return values.map(csvCell).joined(separator: ",")
        }
        do { try ([header] + rows).joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8); store.notice = "单作品数据已导出。" } catch { store.error = "导出失败：\(error.localizedDescription)" }
    }
    private func csvCell(_ value: String) -> String { "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }
}

struct SnapshotEditor: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    let plan: ContentPlan
    let snapshot: PerformanceSnapshot?
    let importedFromScreenshot: Bool
    @StoredState private var capturedAt: String
    @StoredState private var impressions: String
    @StoredState private var views: String
    @StoredState private var likes: String
    @StoredState private var favorites: String
    @StoredState private var comments: String
    @StoredState private var followers: String
    @StoredState private var coverRate: String
    @StoredState private var completionRate: String
    @StoredState private var twoSecondExitRate: String
    @StoredState private var fiveSecondCompletionRate: String
    @StoredState private var bulletComments: String
    @StoredState private var citations: String
    @StoredState private var shares: String
    @StoredState private var averageWatchSeconds: String
    @StoredState private var sixtySecondPlays: String
    @StoredState private var platformInteractionRate: String
    @StoredState private var note: String

    init(plan: ContentPlan, snapshot: PerformanceSnapshot?, importedFromScreenshot: Bool = false) {
        self.plan = plan; self.snapshot = snapshot; self.importedFromScreenshot = importedFromScreenshot
        let formatter = DateFormatter(); formatter.dateFormat = "yyyy-MM-dd HH:mm"; formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
        _capturedAt = StoredState(initialValue: snapshot?.capturedAt ?? formatter.string(from: Date()))
        _impressions = StoredState(initialValue: snapshot.map { "\($0.impressions)" } ?? "")
        _views = StoredState(initialValue: snapshot.map { "\($0.views)" } ?? "")
        _likes = StoredState(initialValue: snapshot.map { "\($0.likes)" } ?? "")
        _favorites = StoredState(initialValue: snapshot.map { "\($0.favorites)" } ?? "")
        _comments = StoredState(initialValue: snapshot.map { "\($0.comments)" } ?? "")
        _followers = StoredState(initialValue: snapshot.map { "\($0.newFollowers)" } ?? "")
        _coverRate = StoredState(initialValue: snapshot.map { String($0.coverClickRate) } ?? "")
        _completionRate = StoredState(initialValue: snapshot.map { String($0.completionRate) } ?? "")
        _twoSecondExitRate = StoredState(initialValue: snapshot?.twoSecondExitRate.map { String($0) } ?? "")
        _fiveSecondCompletionRate = StoredState(initialValue: snapshot?.fiveSecondCompletionRate.map { String($0) } ?? "")
        _bulletComments = StoredState(initialValue: snapshot?.bulletComments.map { String($0) } ?? "")
        _citations = StoredState(initialValue: snapshot?.citations.map { String($0) } ?? "")
        _shares = StoredState(initialValue: snapshot?.shares.map { String($0) } ?? "")
        _averageWatchSeconds = StoredState(initialValue: snapshot?.averageWatchSeconds.map { String($0) } ?? "")
        _sixtySecondPlays = StoredState(initialValue: snapshot?.sixtySecondPlays.map { String($0) } ?? "")
        _platformInteractionRate = StoredState(initialValue: snapshot?.platformInteractionRate.map { String($0) } ?? "")
        _note = StoredState(initialValue: snapshot?.note ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text(importedFromScreenshot ? "核对截图识别结果" : (snapshot == nil ? "录入数据快照" : "编辑数据快照")).font(.title2.weight(.semibold))
                    Text(plan.title).font(.system(size: 12)).foregroundStyle(Palette.accent)
                }
                Spacer()
                if importedFromScreenshot { Tag(text: "图片已在本机识别", tint: Palette.accent) }
            }
            if importedFromScreenshot { Text("识别可能受截图裁剪、字体和单位影响；保存前请快速扫一遍，未识别字段可留空。").font(.system(size: 11)).foregroundStyle(Palette.muted) }
            Form {
                TextField("快照时间", text: $capturedAt)
                Section("1 · 流量转化") {
                    HStack { TextField("曝光数", text: $impressions); TextField("观看数", text: $views); TextField("封面点击率 %", text: $coverRate) }
                }
                Section("2 · 开头吸引力") {
                    HStack { TextField("2 秒退出率 %", text: $twoSecondExitRate); TextField("5 秒完播率 %", text: $fiveSecondCompletionRate) }
                }
                Section("3 · 互动表现") {
                    HStack { TextField("平台互动率 %", text: $platformInteractionRate); TextField("点赞数", text: $likes); TextField("评论数", text: $comments) }
                    HStack { TextField("弹幕数", text: $bulletComments); TextField("收藏数", text: $favorites); TextField("被引用数", text: $citations); TextField("分享数", text: $shares) }
                    LabeledContent("互动率") { Text(previewInteractionRate) }
                }
                Section("4 · 内容深度") {
                    HStack { TextField("平均观看时长（秒）", text: $averageWatchSeconds); TextField("60 秒播放数", text: $sixtySecondPlays) }
                    HStack { TextField("全片完播率 %", text: $completionRate); TextField("涨粉数", text: $followers) }
                }
                TextField("人工备注，例如发布动作或异常情况", text: $note, axis: .vertical).lineLimit(3...5)
            }.textFieldStyle(.roundedBorder).formStyle(.grouped)
            HStack { Button("取消") { dismiss() }.keyboardShortcut(.cancelAction); Spacer(); Button("保存快照") { save() }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction) }
        }.padding(28).frame(width: 760, height: 720)
    }
    private var previewInteractionRate: String {
        if let reported = Double(platformInteractionRate.trimmingCharacters(in: .whitespacesAndNewlines)) { return String(format: "平台 %.2f%%", reported) }
        let denominator = max(0, Int(views) ?? 0); guard denominator > 0 else { return "—" }
        let total = [likes, favorites, comments, bulletComments, citations, shares].reduce(0) { $0 + max(0, Int($1) ?? 0) }
        return String(format: "按互动总数/观看自动计算 %.2f%%", Double(total) / Double(denominator) * 100)
    }
    private func save() {
        let result = PerformanceSnapshot(id: snapshot?.id ?? UUID(), planID: plan.id, capturedAt: capturedAt.trimmingCharacters(in: .whitespacesAndNewlines), impressions: number(impressions), views: number(views), likes: number(likes), favorites: number(favorites), comments: number(comments), newFollowers: number(followers), coverClickRate: rate(coverRate), completionRate: rate(completionRate), note: note.trimmingCharacters(in: .whitespacesAndNewlines), twoSecondExitRate: optionalRate(twoSecondExitRate), fiveSecondCompletionRate: optionalRate(fiveSecondCompletionRate), bulletComments: optionalNumber(bulletComments), citations: optionalNumber(citations), shares: optionalNumber(shares), averageWatchSeconds: optionalDouble(averageWatchSeconds), sixtySecondPlays: optionalNumber(sixtySecondPlays), platformInteractionRate: optionalRate(platformInteractionRate))
        store.upsertSnapshot(result)
        if store.error == nil { dismiss() }
    }
    private func number(_ text: String) -> Int { max(0, Int(text.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0) }
    private func rate(_ text: String) -> Double { min(100, max(0, Double(text.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0)) }
    private func optionalNumber(_ text: String) -> Int? { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : number(text) }
    private func optionalRate(_ text: String) -> Double? { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : rate(text) }
    private func optionalDouble(_ text: String) -> Double? { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : max(0, Double(text) ?? 0) }
}

struct TrendChart: View {
    let snapshots: [PerformanceSnapshot]
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text("增长趋势").font(.system(size: 15, weight: .semibold)); Spacer(); Label("播放/阅读", systemImage: "circle.fill").foregroundStyle(Palette.accent); Label("互动量", systemImage: "circle.fill").foregroundStyle(.orange) }.font(.system(size: 10))
            GeometryReader { geometry in
                let viewValues = snapshots.map { Double($0.views) }
                let interactionValues = snapshots.map { Double($0.interactionCount) }
                ZStack {
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: geometry.size.height)); path.addLine(to: CGPoint(x: geometry.size.width, y: geometry.size.height))
                    }.stroke(Palette.muted.opacity(0.25), lineWidth: 1)
                    chartPath(values: viewValues, size: geometry.size).stroke(Palette.accent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    chartPath(values: interactionValues, size: geometry.size).stroke(Color.orange, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }
            }
            HStack { ForEach(snapshots) { Text($0.capturedAt).font(.system(size: 8)).foregroundStyle(Palette.muted).lineLimit(1).frame(maxWidth: .infinity) } }.frame(height: 18)
        }
    }
    private func chartPath(values: [Double], size: CGSize) -> Path {
        var path = Path(); guard !values.isEmpty else { return path }
        let maxValue = max(values.max() ?? 0, 1)
        for index in values.indices {
            let x = values.count == 1 ? size.width / 2 : CGFloat(index) / CGFloat(values.count - 1) * size.width
            let y = size.height - CGFloat(values[index] / maxValue) * max(1, size.height - 10) - 5
            if index == values.startIndex { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        return path
    }
}
