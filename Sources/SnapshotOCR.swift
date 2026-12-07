import Foundation
import Vision
import AppKit

enum SnapshotOCR {
    static func recognize(url: URL, planID: UUID) throws -> (snapshot: PerformanceSnapshot, text: String) {
        let text = try recognizeText(url: url)
        return (parseRecognizedText(text, planID: planID), text)
    }

    static func recognizeText(url: URL) throws -> String {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        let handler = VNImageRequestHandler(url: url)
        try handler.perform([request])
        let observations = (request.results ?? []).sorted {
            if abs($0.boundingBox.midY - $1.boundingBox.midY) > 0.02 { return $0.boundingBox.midY > $1.boundingBox.midY }
            return $0.boundingBox.minX < $1.boundingBox.minX
        }
        let text = observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw OCRError.noText }
        return text
    }

    static func mergeRecognizedText(_ pages: [String]) -> String {
        pages.enumerated().compactMap { index, page in
            let clean = page.trimmingCharacters(in: .whitespacesAndNewlines)
            return clean.isEmpty ? nil : "【第 \(index + 1) 张截图】\n\(clean)"
        }.joined(separator: "\n\n")
    }

    static func parseRecognizedText(_ text: String, planID: UUID) -> PerformanceSnapshot {
        let parser = MetricsParser(text: text)
        let formatter = DateFormatter(); formatter.dateFormat = "yyyy-MM-dd HH:mm"; formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
        return PerformanceSnapshot(
            planID: planID,
            capturedAt: formatter.string(from: Date()),
            impressions: parser.integer(["曝光数", "曝光量", "笔记曝光"]) ?? 0,
            views: parser.integer(["观看数", "阅读数", "播放/阅读"]) ?? 0,
            likes: parser.integer(["点赞数", "点赞"]) ?? 0,
            favorites: parser.integer(["收藏数", "收藏"]) ?? 0,
            comments: parser.integer(["评论数", "评论"]) ?? 0,
            newFollowers: parser.integer(["涨粉数", "新增粉丝", "涨粉"]) ?? 0,
            coverClickRate: parser.rate(["封面点击率"]) ?? 0,
            completionRate: parser.rate(["全片完播率", "(?<!5秒)完播率"]) ?? 0,
            note: "由小红书数据截图识别；请在保存前核对数值。",
            twoSecondExitRate: parser.rate(["2秒退出率", "2s退出率"]),
            fiveSecondCompletionRate: parser.rate(["5秒完播率", "5s完播率"]),
            bulletComments: parser.integer(["弹幕数", "弹幕"]),
            citations: parser.integer(["被引用数", "引用数", "被引用"]),
            shares: parser.integer(["分享数", "分享"]),
            averageWatchSeconds: parser.durationSeconds(["平均观看时长", "平均播放时长"]),
            sixtySecondPlays: parser.integer(["60秒播放数", "60s播放数"]),
            platformInteractionRate: parser.rate(["互动率"])
        )
    }

    static func merge(_ snapshots: [PerformanceSnapshot], planID: UUID) -> PerformanceSnapshot? {
        guard var result = snapshots.first else { return nil }
        result.id = UUID(); result.planID = planID
        for item in snapshots.dropFirst() {
            result.impressions = max(result.impressions, item.impressions)
            result.views = max(result.views, item.views)
            result.likes = max(result.likes, item.likes)
            result.favorites = max(result.favorites, item.favorites)
            result.comments = max(result.comments, item.comments)
            result.newFollowers = max(result.newFollowers, item.newFollowers)
            result.coverClickRate = max(result.coverClickRate, item.coverClickRate)
            result.completionRate = max(result.completionRate, item.completionRate)
            result.twoSecondExitRate = maxOptional(result.twoSecondExitRate, item.twoSecondExitRate)
            result.fiveSecondCompletionRate = maxOptional(result.fiveSecondCompletionRate, item.fiveSecondCompletionRate)
            result.bulletComments = maxOptional(result.bulletComments, item.bulletComments)
            result.citations = maxOptional(result.citations, item.citations)
            result.shares = maxOptional(result.shares, item.shares)
            result.averageWatchSeconds = maxOptional(result.averageWatchSeconds, item.averageWatchSeconds)
            result.sixtySecondPlays = maxOptional(result.sixtySecondPlays, item.sixtySecondPlays)
            result.platformInteractionRate = maxOptional(result.platformInteractionRate, item.platformInteractionRate)
        }
        result.note = "由 \(snapshots.count) 张小红书数据截图合并识别；请在保存前核对数值。"
        return result
    }

    private static func maxOptional<T: Comparable>(_ left: T?, _ right: T?) -> T? {
        switch (left, right) {
        case let (l?, r?): return max(l, r)
        case let (l?, nil): return l
        case let (nil, r?): return r
        default: return nil
        }
    }

    enum OCRError: LocalizedError {
        case noText
        var errorDescription: String? { "没有从图片中识别到文字。请上传小红书作品数据页的清晰完整截图。" }
    }

    private struct MetricsParser {
        let text: String
        init(text: String) {
            self.text = text
                .replacingOccurrences(of: "，", with: ",")
                .replacingOccurrences(of: "％", with: "%")
                .replacingOccurrences(of: "：", with: ":")
        }
        func integer(_ labels: [String]) -> Int? {
            guard let raw = capture(labels, value: #"([0-9][0-9,]*(?:\.[0-9]+)?\s*[万wW]?)"#) else { return nil }
            let cleaned = raw.replacingOccurrences(of: ",", with: "").replacingOccurrences(of: " ", with: "")
            let multiplier = cleaned.lowercased().hasSuffix("w") || cleaned.hasSuffix("万") ? 10_000.0 : 1.0
            let number = cleaned.replacingOccurrences(of: "万", with: "").replacingOccurrences(of: "w", with: "", options: .caseInsensitive)
            guard let value = Double(number) else { return nil }
            return max(0, Int((value * multiplier).rounded()))
        }
        func rate(_ labels: [String]) -> Double? {
            guard let raw = capture(labels, value: #"([0-9]+(?:\.[0-9]+)?)\s*%?"#), let value = Double(raw) else { return nil }
            return min(100, max(0, value))
        }
        func durationSeconds(_ labels: [String]) -> Double? {
            guard let raw = capture(labels, value: #"([0-9]+:[0-9]{1,2}|[0-9]+(?:\.[0-9]+)?)\s*(?:秒|s)?"#) else { return nil }
            if raw.contains(":") {
                let parts = raw.split(separator: ":").compactMap { Double($0) }
                if parts.count == 2 { return parts[0] * 60 + parts[1] }
            }
            return Double(raw)
        }
        private func capture(_ labels: [String], value: String) -> String? {
            let labelPattern = labels.joined(separator: "|")
            let pattern = "(?:\(labelPattern))\\s*[:：]?\\s*\(value)"
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
                  let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
                  match.numberOfRanges > 1,
                  let range = Range(match.range(at: 1), in: text) else { return nil }
            return String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
}
