import Foundation
import Combine

final class WorkStore: ObservableObject {
    @Published var entries: [WorkEntry] = []
    @Published var adjustments: [Adjustment] = []
    @Published var marks: [String: MarkType] = [:]
    @Published var settled: [String: Bool] = [:]
    @Published var settings: AppSettings = AppSettings()

    var dataFileURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("workhours.json")
    }

    init() {
        load()
    }

    func load() {
        guard let data = try? Data(contentsOf: dataFileURL) else { return }
        guard let d = try? JSONDecoder().decode(AppData.self, from: data) else { return }
        apply(d)
    }

    private func apply(_ d: AppData) {
        entries = d.entries
        adjustments = d.adjustments
        marks = d.marks
        settled = d.settled
        settings = d.settings
        normalize()
    }

    /// Fill in salary links for data saved by an older version.
    private func normalize() {
        if settings.salaries.isEmpty {
            settings.salaries = [Salary(name: "默认薪水", hourlyRate: 20)]
        }
        let firstId = settings.salaries[0].id
        var changed = false
        for i in entries.indices {
            let ok = entries[i].salaryId != nil
                && settings.salaries.contains { $0.id == entries[i].salaryId }
            if !ok {
                entries[i].salaryId = firstId
                changed = true
            }
        }
        if settings.lastSalaryId == nil
            || !settings.salaries.contains(where: { $0.id == settings.lastSalaryId }) {
            settings.lastSalaryId = firstId
        }
        if changed { save() }
    }

    func save() {
        let d = AppData(entries: entries, adjustments: adjustments,
                        marks: marks, settled: settled, settings: settings)
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(d) {
            try? data.write(to: dataFileURL, options: .atomic)
        }
    }

    func exportData() -> URL {
        save()
        return dataFileURL
    }

    func importData(_ data: Data) -> Bool {
        guard let d = try? JSONDecoder().decode(AppData.self, from: data) else { return false }
        apply(d)
        return true
    }

    func clearAll() {
        entries = []
        adjustments = []
        marks = [:]
        settled = [:]
        save()
    }

    // MARK: - Salaries

    func salary(_ id: UUID?) -> Salary? {
        guard let id = id else { return nil }
        return settings.salaries.first { $0.id == id }
    }

    func salaryName(_ id: UUID?) -> String {
        salary(id)?.name ?? "未分类"
    }

    func salaryRate(_ id: UUID?) -> Double {
        salary(id)?.hourlyRate ?? settings.salaries.first?.hourlyRate ?? 0
    }

    func visibleSalaries() -> [Salary] {
        settings.salaries.filter { !$0.hidden }
    }

    /// Salaries that can be chosen when punching. Falls back to all if every one is hidden.
    func pickableSalaries() -> [Salary] {
        let v = visibleSalaries()
        return v.isEmpty ? settings.salaries : v
    }

    func addSalary(name: String, rate: Double) {
        let s = Salary(name: name, hourlyRate: rate)
        settings.salaries.append(s)
        if settings.lastSalaryId == nil || !settings.salaries.contains(where: { $0.id == settings.lastSalaryId }) {
            settings.lastSalaryId = s.id
        }
        save()
    }

    func updateSalary(id: UUID, name: String, rate: Double) {
        guard let i = settings.salaries.firstIndex(where: { $0.id == id }) else { return }
        settings.salaries[i].name = name
        settings.salaries[i].hourlyRate = rate
        save()
    }

    func toggleSalaryHidden(id: UUID) {
        guard let i = settings.salaries.firstIndex(where: { $0.id == id }) else { return }
        settings.salaries[i].hidden.toggle()
        save()
    }

    func deleteSalary(id: UUID) {
        if entries.contains(where: { $0.salaryId == id }) { return }
        if settings.salaries.count <= 1 { return }
        settings.salaries.removeAll { $0.id == id }
        if settings.lastSalaryId == id {
            settings.lastSalaryId = settings.salaries.first?.id
        }
        save()
    }

    func entryIncome(_ e: WorkEntry) -> Double {
        e.hours * salaryRate(e.salaryId)
    }

    // MARK: - Queries

    func entriesFor(day: String) -> [WorkEntry] {
        entries.filter { $0.day == day }.sorted { ($0.start, $0.hours) < ($1.start, $1.hours) }
    }

    func dayHours(_ day: String) -> Double {
        entries.filter { $0.day == day }.reduce(0) { $0 + $1.hours }
    }

    func monthHours(_ month: String) -> Double {
        entries.filter { $0.day.hasPrefix(month) }.reduce(0) { $0 + $1.hours }
    }

    func monthHours(_ month: String, salary: Salary) -> Double {
        entries.filter { $0.day.hasPrefix(month) && $0.salaryId == salary.id }
            .reduce(0) { $0 + $1.hours }
    }

    func monthWorkIncome(_ month: String) -> Double {
        entries.filter { $0.day.hasPrefix(month) }.reduce(0) { $0 + entryIncome($1) }
    }

    func monthIncome(_ month: String, salary: Salary) -> Double {
        monthHours(month, salary: salary) * salary.hourlyRate
    }

    func monthBonus(_ month: String) -> Double {
        adjustments.filter { $0.day.hasPrefix(month) && $0.kind == .bonus }
            .reduce(0) { $0 + $1.amount }
    }

    func monthDeduction(_ month: String) -> Double {
        adjustments.filter { $0.day.hasPrefix(month) && $0.kind == .deduction }
            .reduce(0) { $0 + $1.amount }
    }

    func monthAdjustNet(_ month: String) -> Double {
        monthBonus(month) - monthDeduction(month)
    }

    func monthIncome(_ month: String) -> Double {
        monthWorkIncome(month) + monthAdjustNet(month)
    }

    func workedDays(_ month: String) -> Int {
        Set(entries.filter { $0.day.hasPrefix(month) }.map { $0.day }).count
    }

    func allMonths() -> [String] {
        var s = Set(entries.map { String($0.day.prefix(7)) })
        s.formUnion(adjustments.map { String($0.day.prefix(7)) })
        s.insert(DateUtil.currentMonthKey())
        return s.sorted(by: >)
    }

    func isSettled(_ month: String) -> Bool {
        settled[month] ?? false
    }

    // MARK: - Mutations

    func addEntry(_ e: WorkEntry) {
        entries.append(e)
        save()
    }

    func deleteEntry(id: UUID) {
        entries.removeAll { $0.id == id }
        save()
    }

    func addAdjustment(_ a: Adjustment) {
        adjustments.append(a)
        save()
    }

    func deleteAdjustment(id: UUID) {
        adjustments.removeAll { $0.id == id }
        save()
    }

    func setMark(_ day: String, _ type: MarkType?) {
        if let t = type {
            marks[day] = t
        } else {
            marks[day] = nil
        }
        save()
    }

    func toggleSettled(_ month: String) {
        settled[month] = !isSettled(month)
        save()
    }
}
