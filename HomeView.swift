import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: WorkStore
    @State private var monthKey: String = DateUtil.currentMonthKey()
    @State private var selectedDay: String = DateUtil.todayKey()
    @State private var showEntrySheet = false
    @State private var showBonus = false
    @State private var showDeduction = false
    @State private var showQuickPunch = false

    private var hours: Double { store.monthHours(monthKey) }
    private var workIncome: Double { store.monthWorkIncome(monthKey) }
    private var adjustNet: Double { store.monthAdjustNet(monthKey) }
    private var income: Double { workIncome + adjustNet }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    header
                    summaryCard
                    calendarCard
                    quickRow
                    punchButton
                    actionButtons
                    dayDetail
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .background(Color.appBg.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showEntrySheet) { DayEntrySheet(day: selectedDay) }
            .sheet(isPresented: $showBonus) { AdjustmentSheet(day: selectedDay, kind: .bonus) }
            .sheet(isPresented: $showDeduction) { AdjustmentSheet(day: selectedDay, kind: .deduction) }
            .sheet(isPresented: $showQuickPunch) { QuickPunchSheet(day: selectedDay) }
        }
    }

    private var header: some View {
        HStack {
            Button {
                monthKey = DateUtil.addMonth(monthKey, -1)
                selectedDay = monthKey + "-01"
            } label: {
                Image(systemName: "chevron.left").font(.system(size: 16, weight: .semibold))
            }
            Text(DateUtil.monthTitle(monthKey))
                .font(.system(size: 22, weight: .semibold))
            Spacer()
            Button {
                monthKey = DateUtil.addMonth(monthKey, 1)
                selectedDay = monthKey + "-01"
            } label: {
                Image(systemName: "chevron.right").font(.system(size: 16, weight: .semibold))
            }
        }
        .foregroundStyle(.white)
        .padding(.top, 4)
    }

    private var summaryCard: some View {
        HStack(spacing: 0) {
            summaryCol("总工时", fmtNum(hours) + "h")
            summaryCol("工时收入", fmtNum(workIncome) + "元")
            summaryCol("补贴+扣款", fmtSigned(adjustNet) + "元")
            summaryCol("总收入", fmtNum(income) + "元")
        }
        .padding(.vertical, 14)
        .background(
            LinearGradient(colors: [Color(hex: 0x22D07A), Color(hex: 0x0E8A4C)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func summaryCol(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.system(size: 11)).foregroundStyle(.white.opacity(0.85))
            Text(value).font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
    }

    private var calendarCard: some View {
        let layout = DateUtil.monthStructure(monthKey)
        let today = DateUtil.todayKey()
        let weekdays = ["一", "二", "三", "四", "五", "六", "日"]
        return VStack(spacing: 6) {
            HStack(spacing: 0) {
                ForEach(weekdays, id: \.self) { w in
                    Text(w).font(.system(size: 12)).foregroundStyle(Color.textDim)
                        .frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7),
                      spacing: 2) {
                ForEach(0..<layout.leadingBlanks, id: \.self) { _ in
                    Color.clear.frame(height: 62)
                }
                ForEach(1...layout.days, id: \.self) { d in
                    calendarCell(dayNumber: d, today: today)
                }
            }
        }
        .padding(12)
        .background(Color.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func calendarCell(dayNumber: Int, today: String) -> some View {
        let key = monthKey + "-" + String(format: "%02d", dayNumber)
        let selected = key == selectedDay
        let isToday = key == today
        let mark = store.marks[key]
        let h = store.dayHours(key)
        let hasAdj = store.adjustments.contains { $0.day == key }
        return Button {
            selectedDay = key
        } label: {
            VStack(spacing: 2) {
                Text("\(dayNumber)")
                    .font(.system(size: 17, weight: selected || isToday ? .bold : .regular))
                    .foregroundStyle(selected ? Color.black : (isToday ? Color.accent : Color.white))
                Text(DateUtil.lunarLabel(for: DateUtil.date(fromDay: key)))
                    .font(.system(size: 9))
                    .foregroundStyle(selected ? Color.black.opacity(0.7) : Color.textDim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                HStack(spacing: 2) {
                    if h > 0 { Circle().fill(selected ? Color.black : Color.accent).frame(width: 4, height: 4) }
                    if mark != nil { Circle().fill(Color.orange).frame(width: 4, height: 4) }
                    if hasAdj { Circle().fill(Color.pink).frame(width: 4, height: 4) }
                }
                .frame(height: 5)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 62)
            .background(selected ? Color.accent
                        : (mark != nil ? Color.accent.opacity(0.12) : Color.clear))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }

    private var quickRow: some View {
        HStack {
            Button {
                showQuickPunch = true
            } label: {
                Text("添加快捷打卡").font(.system(size: 13)).foregroundStyle(Color.textDim)
            }
            Spacer()
            Button {
                store.toggleSettled(monthKey)
            } label: {
                Text(store.isSettled(monthKey) ? "已结算 ✓" : "设置已结算")
                    .font(.system(size: 13))
                    .foregroundStyle(store.isSettled(monthKey) ? Color.accent : Color.textDim)
            }
        }
    }

    private var punchButton: some View {
        Button {
            showEntrySheet = true
        } label: {
            Text("\(selectedDay) 工时打卡")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.accent)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                actionButton("添加补贴") { showBonus = true }
                actionButton("添加扣款") { showDeduction = true }
            }
            HStack(spacing: 10) {
                actionButton("设置请假") { store.setMark(selectedDay, .leave) }
                actionButton("设置休息") { store.setMark(selectedDay, .rest) }
            }
            if let m = store.marks[selectedDay] {
                Button {
                    store.setMark(selectedDay, nil)
                } label: {
                    Text("取消 \(m.rawValue) 标记")
                        .font(.system(size: 12)).foregroundStyle(Color.textDim)
                }
            }
        }
    }

    private func actionButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(Color.cardBg)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }

    private var dayDetail: some View {
        let list = store.entriesFor(day: selectedDay)
        let adjs = store.adjustments.filter { $0.day == selectedDay }
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(DateUtil.titleDay(selectedDay) + " 记录")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                if let m = store.marks[selectedDay] {
                    Text(m.rawValue).font(.system(size: 11)).foregroundStyle(Color.orange)
                }
            }
            if list.isEmpty && adjs.isEmpty {
                Text("这一天还没有记录，点上面的按钮打卡。")
                    .font(.system(size: 12)).foregroundStyle(Color.textDim)
            }
            ForEach(list) { e in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(fmtNum(e.hours)) 小时" + (e.note.isEmpty ? "" : " · \(e.note)"))
                            .font(.system(size: 14)).foregroundStyle(.white)
                        Text("\(store.salaryName(e.salaryId)) · \(fmtNum(store.entryIncome(e))) 元")
                            .font(.system(size: 11)).foregroundStyle(Color.accent)
                        if !e.start.isEmpty && !e.end.isEmpty {
                            Text("\(e.start) - \(e.end)" + (e.breakMinutes > 0 ? "（扣 \(e.breakMinutes) 分）" : ""))
                                .font(.system(size: 11)).foregroundStyle(Color.textDim)
                        }
                    }
                    Spacer()
                    Button {
                        store.deleteEntry(id: e.id)
                    } label: {
                        Image(systemName: "trash").foregroundStyle(Color.textDim)
                    }
                }
                .padding(.vertical, 4)
            }
            ForEach(adjs) { a in
                HStack {
                    Text("\(a.kind.rawValue) \(fmtNum(a.amount)) 元" + (a.note.isEmpty ? "" : " · \(a.note)"))
                        .font(.system(size: 13))
                        .foregroundStyle(a.kind == .bonus ? Color.accent : Color.red)
                    Spacer()
                    Button {
                        store.deleteAdjustment(id: a.id)
                    } label: {
                        Image(systemName: "trash").foregroundStyle(Color.textDim)
                    }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Day entry sheet

struct DayEntrySheet: View {
    @EnvironmentObject var store: WorkStore
    @Environment(\.dismiss) var dismiss
    let day: String

    @State private var hoursText = "8"
    @State private var useTime = false
    @State private var startTime = Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var endTime = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var breakMinutes = 60
    @State private var note = ""
    @State private var salaryId: UUID? = nil

    private var computedHours: Double {
        let secs = endTime.timeIntervalSince(startTime)
        if secs <= 0 { return 0 }
        let h = secs / 3600.0 - Double(breakMinutes) / 60.0
        return max(0, (h * 2).rounded() / 2)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("薪水") {
                    Picker("薪水", selection: $salaryId) {
                        ForEach(store.pickableSalaries()) { s in
                            Text("\(s.name)（\(fmtNum(s.hourlyRate))元/时）").tag(Optional(s.id))
                        }
                    }
                }
                Section("时间") {
                    Toggle("按时段计算", isOn: $useTime)
                    if useTime {
                        DatePicker("开始", selection: $startTime, displayedComponents: .hourAndMinute)
                        DatePicker("结束", selection: $endTime, displayedComponents: .hourAndMinute)
                        Stepper("扣除休息 \(breakMinutes) 分钟", value: $breakMinutes, in: 0...240, step: 15)
                        HStack {
                            Text("结果")
                            Spacer()
                            Text("\(fmtNum(computedHours)) 小时").foregroundStyle(Color.accent)
                        }
                    } else {
                        HStack {
                            Text("小时数")
                            TextField("8", text: $hoursText)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                            Text("小时").foregroundStyle(.secondary)
                        }
                        HStack(spacing: 8) {
                            ForEach([4.0, 8.0, 10.0, 12.0], id: \.self) { v in
                                Button(fmtNum(v) + "h") { hoursText = fmtNum(v) }
                                    .buttonStyle(.bordered)
                                    .tint(Color.accent)
                            }
                        }
                    }
                }
                Section("备注") {
                    TextField("可选", text: $note)
                }
                Section {
                    Button("保存") { save() }
                        .frame(maxWidth: .infinity)
                        .bold()
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.appBg)
            .navigationTitle("工时打卡 · " + day)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
            .onAppear {
                if salaryId == nil {
                    let list = store.pickableSalaries()
                    if let last = store.settings.lastSalaryId,
                       list.contains(where: { $0.id == last }) {
                        salaryId = last
                    } else {
                        salaryId = list.first?.id
                    }
                }
                if breakMinutes == 60 { breakMinutes = store.settings.defaultBreakMinutes }
            }
        }
    }

    private func save() {
        let h = useTime ? computedHours : (Double(hoursText) ?? 0)
        if h <= 0 { return }
        guard let sid = salaryId else { return }
        store.settings.lastSalaryId = sid
        let e = WorkEntry(day: day, hours: h,
                          start: useTime ? DateUtil.hm(startTime) : "",
                          end: useTime ? DateUtil.hm(endTime) : "",
                          breakMinutes: useTime ? breakMinutes : 0,
                          note: note,
                          salaryId: sid)
        store.addEntry(e)
        dismiss()
    }
}

// MARK: - Adjustment sheet

struct AdjustmentSheet: View {
    @EnvironmentObject var store: WorkStore
    @Environment(\.dismiss) var dismiss
    let day: String
    let kind: AdjustKind

    @State private var amountText = ""
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                Section(kind.rawValue) {
                    HStack {
                        Text("金额")
                        TextField("0", text: $amountText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                        Text("元").foregroundStyle(.secondary)
                    }
                    TextField("备注", text: $note)
                }
                Section {
                    Button("保存") {
                        let a = Double(amountText) ?? 0
                        if a > 0 {
                            store.addAdjustment(Adjustment(day: day, kind: kind, amount: a, note: note))
                            dismiss()
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .bold()
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.appBg)
            .navigationTitle(kind.rawValue + " · " + day)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Quick punch sheet

struct QuickPunchSheet: View {
    @EnvironmentObject var store: WorkStore
    @Environment(\.dismiss) var dismiss
    let day: String

    @State private var name = ""
    @State private var hoursText = ""
    @State private var salaryId: UUID? = nil

    var body: some View {
        NavigationStack {
            Form {
                Section("薪水") {
                    Picker("薪水", selection: $salaryId) {
                        ForEach(store.pickableSalaries()) { s in
                            Text("\(s.name)（\(fmtNum(s.hourlyRate))元/时）").tag(Optional(s.id))
                        }
                    }
                }
                Section("快捷打卡（点一下，给 \(day) 记上）") {
                    ForEach(store.settings.quickPunches) { q in
                        HStack {
                            Text(q.name)
                            Spacer()
                            Button("\(fmtNum(q.hours)) 小时") {
                                guard let sid = salaryId else { return }
                                store.settings.lastSalaryId = sid
                                store.addEntry(WorkEntry(day: day, hours: q.hours, salaryId: sid))
                                dismiss()
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                    .onDelete { idx in
                        store.settings.quickPunches.remove(atOffsets: idx)
                        store.save()
                    }
                }
                Section("加一个快捷项") {
                    TextField("名称（如：白班）", text: $name)
                    TextField("小时数", text: $hoursText).keyboardType(.decimalPad)
                    Button("添加") {
                        let h = Double(hoursText) ?? 0
                        if h > 0 && !name.isEmpty {
                            store.settings.quickPunches.append(QuickPunch(name: name, hours: h))
                            name = ""
                            hoursText = ""
                            store.save()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.appBg)
            .navigationTitle("快捷打卡")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .onAppear {
                if salaryId == nil {
                    let list = store.pickableSalaries()
                    if let last = store.settings.lastSalaryId,
                       list.contains(where: { $0.id == last }) {
                        salaryId = last
                    } else {
                        salaryId = list.first?.id
                    }
                }
            }
        }
    }
}
