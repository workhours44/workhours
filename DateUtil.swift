import Foundation

enum DateUtil {
    static let dayFmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static let hmFmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "HH:mm"
        return f
    }()

    static func hm(_ date: Date) -> String { hmFmt.string(from: date) }

    static func dayKey(_ date: Date) -> String { dayFmt.string(from: date) }

    static func date(fromDay key: String) -> Date {
        dayFmt.date(from: key) ?? Date()
    }

    static func todayKey() -> String { dayKey(Date()) }

    static func monthKey(_ date: Date) -> String {
        String(dayKey(date).prefix(7))
    }

    static func currentMonthKey() -> String { monthKey(Date()) }

    static func monthTitle(_ month: String) -> String {
        let p = month.split(separator: "-")
        guard p.count == 2, let y = Int(p[0]), let m = Int(p[1]) else { return month }
        return "\(y)年\(m)月"
    }

    static func titleDay(_ key: String) -> String {
        let p = key.split(separator: "-")
        guard p.count == 3, let m = Int(p[1]), let d = Int(p[2]) else { return key }
        return "\(m)月\(d)日"
    }

    static func addMonth(_ month: String, _ delta: Int) -> String {
        let cal = Calendar(identifier: .gregorian)
        guard let base = dayFmt.date(from: month + "-01"),
              let d = cal.date(byAdding: .month, value: delta, to: base) else { return month }
        return monthKey(d)
    }

    /// Returns leading blank cells (Monday-first) and the number of days.
    static func monthStructure(_ month: String) -> (leadingBlanks: Int, days: Int) {
        let cal = Calendar(identifier: .gregorian)
        guard let first = dayFmt.date(from: month + "-01") else { return (0, 30) }
        let range = cal.range(of: .day, in: .month, for: first)
        let days = range?.count ?? 30
        let weekday = cal.component(.weekday, from: first) // Sunday = 1
        let blanks = (weekday + 5) % 7
        return (blanks, days)
    }

    static func monthKeys(endingAt month: String, count: Int) -> [String] {
        var result: [String] = []
        var cur = month
        for _ in 0..<count {
            result.append(cur)
            cur = addMonth(cur, -1)
        }
        return result.reversed()
    }

    // MARK: - Chinese lunar calendar + solar terms

    private static let lunarMonths = [
        "正月", "二月", "三月", "四月", "五月", "六月",
        "七月", "八月", "九月", "十月", "冬月", "腊月"
    ]
    private static let lunarDays = [
        "初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
        "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
        "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十"
    ]

    private static let solarTerms: [(month: Int, c: Double, name: String)] = [
        (1, 5.4055, "小寒"), (1, 20.12, "大寒"),
        (2, 3.87, "立春"), (2, 18.73, "雨水"),
        (3, 5.63, "惊蛰"), (3, 20.646, "春分"),
        (4, 4.81, "清明"), (4, 20.1, "谷雨"),
        (5, 5.52, "立夏"), (5, 21.04, "小满"),
        (6, 5.678, "芒种"), (6, 21.37, "夏至"),
        (7, 7.108, "小暑"), (7, 22.83, "大暑"),
        (8, 7.5, "立秋"), (8, 23.13, "处暑"),
        (9, 7.646, "白露"), (9, 23.042, "秋分"),
        (10, 8.318, "寒露"), (10, 23.438, "霜降"),
        (11, 7.438, "立冬"), (11, 22.36, "小雪"),
        (12, 7.18, "大雪"), (12, 21.94, "冬至")
    ]

    static func lunarLabel(for date: Date) -> String {
        let cal = Calendar(identifier: .gregorian)
        let year = cal.component(.year, from: date)
        let month = cal.component(.month, from: date)
        let day = cal.component(.day, from: date)
        if let term = solarTerm(year: year, month: month, day: day) { return term }
        var chinese = Calendar(identifier: .chinese)
        chinese.timeZone = .current
        let c = chinese.dateComponents([.month, .day], from: date)
        let m = c.month ?? 1
        let d = c.day ?? 1
        if d == 1 {
            let idx = max(0, min(11, m - 1))
            return lunarMonths[idx]
        }
        let idx = max(0, min(29, d - 1))
        return lunarDays[idx]
    }

    private static func solarTerm(year: Int, month: Int, day: Int) -> String? {
        let yy = Double(year % 100)
        let leap = (year % 100 - 1) / 4
        for t in solarTerms where t.month == month {
            let calc = Int(yy * 0.2422 + t.c) - leap
            if calc == day { return t.name }
        }
        return nil
    }
}
