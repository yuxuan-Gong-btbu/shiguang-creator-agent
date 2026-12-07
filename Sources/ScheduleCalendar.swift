import SwiftUI
import Foundation

private struct CreatorScheduleItem: Identifiable {
    let id = UUID()
    let date: Date
    let kind: String
    let title: String
    let detail: String
    var color: Color {
        switch kind { case "活动": return Color(red: 1.00, green: 0.48, blue: 0.18); case "发布": return Palette.accent; default: return Color(red: 0.73, green: 0.16, blue: 0.31) }
    }
}

struct CalendarScheduleView: View {
    @EnvironmentObject var store: AppStore
    @StoredState private var month = CalendarScheduleView.startOfMonth(Date())
    @StoredState private var selectedDay = Calendar.current.startOfDay(for: Date())

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)
    private let weekdays = ["一", "二", "三", "四", "五", "六", "日"]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("创作日历").font(.system(size: 19, weight: .semibold))
                    Text("统一查看活动、计划日期与发布时间；可切换历史和未来月份。").font(.system(size: 11)).foregroundStyle(Palette.muted)
                }
                Spacer()
                Button { moveYear(-1) } label: { Image(systemName: "chevron.left.2") }.help("上一年")
                Button { moveMonth(-1) } label: { Image(systemName: "chevron.left") }.help("上个月")
                Text(monthTitle).font(.system(size: 14, weight: .semibold)).frame(minWidth: 105)
                Button { moveMonth(1) } label: { Image(systemName: "chevron.right") }.help("下个月")
                Button { moveYear(1) } label: { Image(systemName: "chevron.right.2") }.help("下一年")
                Button("今天") { month = Self.startOfMonth(Date()); selectedDay = Calendar.current.startOfDay(for: Date()) }
            }
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(weekdays, id: \.self) { Text($0).font(.system(size: 10, weight: .semibold)).foregroundStyle(Palette.muted).frame(maxWidth: .infinity) }
                ForEach(calendarDays, id: \.self) { day in dayCell(day) }
            }
            let items = entries(on: selectedDay)
            HStack(alignment: .top, spacing: 12) {
                Text(selectedTitle).font(.system(size: 11, weight: .semibold)).foregroundStyle(Palette.accent).frame(width: 92, alignment: .leading)
                if items.isEmpty {
                    Text("这一天还没有活动、计划或发布记录。").font(.system(size: 11)).foregroundStyle(Palette.muted)
                } else {
                    VStack(alignment: .leading, spacing: 7) {
                        ForEach(items) { item in
                            HStack(spacing: 8) {
                                Circle().fill(item.color).frame(width: 7, height: 7)
                                Tag(text: item.kind, tint: item.color)
                                Text(item.title).font(.system(size: 11, weight: .medium)).lineLimit(1)
                                Spacer(); Text(item.detail).font(.system(size: 9)).foregroundStyle(Palette.muted).lineLimit(1)
                            }
                        }
                    }.frame(maxWidth: .infinity)
                }
            }.padding(12).background(Palette.background, in: RoundedRectangle(cornerRadius: 11))
        }.padding(22).background(.white, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Palette.border, lineWidth: 1))
            .shadow(color: Palette.ink.opacity(0.035), radius: 12, y: 4)
    }

    private func dayCell(_ day: Date) -> some View {
        let items = entries(on: day)
        let isCurrentMonth = Calendar.current.isDate(day, equalTo: month, toGranularity: .month)
        let isSelected = Calendar.current.isDate(day, inSameDayAs: selectedDay)
        let isToday = Calendar.current.isDateInToday(day)
        return Button { selectedDay = Calendar.current.startOfDay(for: day) } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("\(Calendar.current.component(.day, from: day))").font(.system(size: 11, weight: isToday ? .bold : .medium))
                    Spacer()
                    if items.count > 2 { Text("+\(items.count - 2)").font(.system(size: 7)).foregroundStyle(Palette.muted) }
                }
                ForEach(Array(items.prefix(2))) { item in
                    HStack(spacing: 4) { Circle().fill(item.color).frame(width: 5, height: 5); Text("\(item.kind) · \(item.title)").font(.system(size: 8)).lineLimit(1) }
                }
                Spacer(minLength: 0)
            }.padding(7).frame(maxWidth: .infinity, minHeight: 58, alignment: .topLeading)
                .foregroundStyle(isCurrentMonth ? Palette.ink : Palette.muted.opacity(0.45))
                .background(isSelected ? Palette.mint : (isToday ? Palette.accent.opacity(0.08) : Color.clear), in: RoundedRectangle(cornerRadius: 9))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(isToday ? Palette.accent.opacity(0.35) : Palette.ink.opacity(0.04)))
        }.buttonStyle(.plain)
    }

    private var scheduleItems: [CreatorScheduleItem] {
        var result: [CreatorScheduleItem] = []
        for activity in store.data.activities where !activity.isExample {
            if let date = Self.parseDate(activity.date) { result.append(CreatorScheduleItem(date: date, kind: "活动", title: activity.title, detail: activity.location)) }
        }
        for plan in store.data.plans {
            if let date = Self.parseDate(plan.targetDate) { result.append(CreatorScheduleItem(date: date, kind: "计划", title: plan.title, detail: plan.stage)) }
            if let published = plan.publishedAt, let date = Self.parseDate(published) { result.append(CreatorScheduleItem(date: date, kind: "发布", title: plan.title, detail: plan.format)) }
        }
        return result.sorted { $0.date < $1.date }
    }
    private func entries(on day: Date) -> [CreatorScheduleItem] { scheduleItems.filter { Calendar.current.isDate($0.date, inSameDayAs: day) } }
    private var calendarDays: [Date] {
        let calendar = Calendar.current
        guard let interval = calendar.dateInterval(of: .month, for: month),
              let firstWeek = calendar.dateInterval(of: .weekOfYear, for: interval.start),
              let finalDay = calendar.date(byAdding: .day, value: -1, to: interval.end),
              let finalWeek = calendar.dateInterval(of: .weekOfYear, for: finalDay) else { return [] }
        var result: [Date] = []; var cursor = firstWeek.start
        while cursor < finalWeek.end { result.append(cursor); cursor = calendar.date(byAdding: .day, value: 1, to: cursor) ?? finalWeek.end }
        return result
    }
    private var monthTitle: String { let f = DateFormatter(); f.dateFormat = "yyyy 年 M 月"; f.timeZone = TimeZone(identifier: "Asia/Shanghai"); return f.string(from: month) }
    private var selectedTitle: String { let f = DateFormatter(); f.dateFormat = "M 月 d 日"; f.timeZone = TimeZone(identifier: "Asia/Shanghai"); return f.string(from: selectedDay) }
    private func moveMonth(_ value: Int) { if let date = Calendar.current.date(byAdding: .month, value: value, to: month) { month = Self.startOfMonth(date); selectedDay = month } }
    private func moveYear(_ value: Int) { if let date = Calendar.current.date(byAdding: .year, value: value, to: month) { month = Self.startOfMonth(date); selectedDay = month } }
    private static func startOfMonth(_ date: Date) -> Date { Calendar.current.dateInterval(of: .month, for: date)?.start ?? date }
    private static func parseDate(_ text: String) -> Date? {
        let candidates: [(String, String)] = [
            (#"\d{4}-\d{2}-\d{2}\s+\d{1,2}:\d{2}"#, "yyyy-MM-dd HH:mm"),
            (#"\d{4}-\d{2}-\d{2}"#, "yyyy-MM-dd"),
            (#"\d{4}年\d{1,2}月\d{1,2}日"#, "yyyy年M月d日"),
            (#"\d{4}/\d{1,2}/\d{1,2}"#, "yyyy/M/d"),
            (#"\d{4}\.\d{1,2}\.\d{1,2}"#, "yyyy.M.d")
        ]
        for (pattern, format) in candidates {
            if let range = text.range(of: pattern, options: .regularExpression) {
                let formatter = DateFormatter(); formatter.dateFormat = format; formatter.timeZone = TimeZone(identifier: "Asia/Shanghai"); formatter.locale = Locale(identifier: "zh_CN")
                if let date = formatter.date(from: String(text[range])) { return date }
            }
        }
        return nil
    }
}
