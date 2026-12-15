import Foundation

enum MarkType: String, Codable {
    case leave = "请假"
    case rest = "休息"
}

enum AdjustKind: String, Codable {
    case bonus = "补贴"
    case deduction = "扣款"
}

struct Salary: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var hourlyRate: Double
    var hidden: Bool = false
}

struct WorkEntry: Codable, Identifiable, Equatable {
    var id = UUID()
    var day: String          // yyyy-MM-dd
    var hours: Double
    var start: String = ""
    var end: String = ""
    var breakMinutes: Int = 0
    var note: String = ""
    var salaryId: UUID? = nil
}

struct Adjustment: Codable, Identifiable, Equatable {
    var id = UUID()
    var day: String
    var kind: AdjustKind
    var amount: Double
    var note: String = ""
}

struct QuickPunch: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var hours: Double
}

struct AppSettings: Codable, Equatable {
    var salaries: [Salary]
    var defaultBreakMinutes: Int
    var quickPunches: [QuickPunch]
    var lastSalaryId: UUID?

    init(salaries: [Salary] = [Salary(name: "默认薪水", hourlyRate: 20)],
         defaultBreakMinutes: Int = 60,
         quickPunches: [QuickPunch] = [
            QuickPunch(name: "白班", hours: 8),
            QuickPunch(name: "夜班", hours: 12)
         ],
         lastSalaryId: UUID? = nil) {
        self.salaries = salaries
        self.defaultBreakMinutes = defaultBreakMinutes
        self.quickPunches = quickPunches
        self.lastSalaryId = lastSalaryId
    }

    private enum CodingKeys: String, CodingKey {
        case salaries, defaultBreakMinutes, quickPunches, hourlyRate, lastSalaryId
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let legacyRate = try c.decodeIfPresent(Double.self, forKey: .hourlyRate)
        var list = try c.decodeIfPresent([Salary].self, forKey: .salaries) ?? []
        if list.isEmpty {
            list = [Salary(name: "默认薪水", hourlyRate: legacyRate ?? 20)]
        }
        salaries = list
        defaultBreakMinutes = try c.decodeIfPresent(Int.self, forKey: .defaultBreakMinutes) ?? 60
        quickPunches = try c.decodeIfPresent([QuickPunch].self, forKey: .quickPunches) ?? [
            QuickPunch(name: "白班", hours: 8),
            QuickPunch(name: "夜班", hours: 12)
        ]
        lastSalaryId = try c.decodeIfPresent(UUID.self, forKey: .lastSalaryId)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(salaries, forKey: .salaries)
        try c.encode(defaultBreakMinutes, forKey: .defaultBreakMinutes)
        try c.encode(quickPunches, forKey: .quickPunches)
        try c.encodeIfPresent(lastSalaryId, forKey: .lastSalaryId)
    }
}

struct AppData: Codable {
    var entries: [WorkEntry] = []
    var adjustments: [Adjustment] = []
    var marks: [String: MarkType] = [:]
    var settled: [String: Bool] = [:]
    var settings: AppSettings = AppSettings()

    init() {}

    init(entries: [WorkEntry], adjustments: [Adjustment],
         marks: [String: MarkType], settled: [String: Bool], settings: AppSettings) {
        self.entries = entries
        self.adjustments = adjustments
        self.marks = marks
        self.settled = settled
        self.settings = settings
    }
}
