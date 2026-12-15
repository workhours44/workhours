import SwiftUI
import UniformTypeIdentifiers

@main
struct GongShiJiApp: App {
    @StateObject private var store = WorkStore()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootTabView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("首页", systemImage: "house.fill") }
            StatsView()
                .tabItem { Label("统计", systemImage: "chart.bar.fill") }
            SalaryView()
                .tabItem { Label("薪水", systemImage: "yensign.circle.fill") }
            AdjustmentListView()
                .tabItem { Label("补扣", systemImage: "gift.fill") }
            ProfileView()
                .tabItem { Label("我的", systemImage: "person.fill") }
        }
        .tint(Color.accent)
    }
}

// MARK: - Statistics

struct StatsView: View {
    @EnvironmentObject var store: WorkStore
    @State private var month = DateUtil.currentMonthKey()
    @State private var mode = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    HStack {
                        Button { month = DateUtil.addMonth(month, -1) } label: {
                            Image(systemName: "chevron.left")
                        }
                        Text(DateUtil.monthTitle(month))
                            .font(.system(size: 20, weight: .semibold))
                        Spacer()
                        Button { month = DateUtil.addMonth(month, 1) } label: {
                            Image(systemName: "chevron.right")
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 4)

                    statsGrid
                    salaryBreakdown
                    chartCard
                }
                .padding(16)
            }
            .background(Color.appBg.ignoresSafeArea())
            .navigationTitle("统计")
        }
    }

    private var statsGrid: some View {
        let days = store.workedDays(month)
        let hours = store.monthHours(month)
        let avg = days > 0 ? hours / Double(days) : 0
        let income = store.monthIncome(month)
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            statBox("出勤天数", "\(days) 天")
            statBox("总工时", fmtNum(hours) + "h")
            statBox("日均工时", fmtNum(avg) + "h")
            statBox("总收入", fmtNum(income) + "元")
        }
    }

    private func statBox(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 12)).foregroundStyle(Color.textDim)
            Text(value).font(.system(size: 20, weight: .bold)).foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var salaryBreakdown: some View {
        let shown = store.settings.salaries.filter {
            store.monthHours(month, salary: $0) > 0 || !$0.hidden
        }
        return VStack(alignment: .leading, spacing: 8) {
            Text("按薪水")
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
            if shown.isEmpty {
                Text("还没有工时记录")
                    .font(.system(size: 12)).foregroundStyle(Color.textDim)
            }
            ForEach(shown) { s in
                HStack {
                    Text("\(s.name)（\(fmtNum(s.hourlyRate))元/时）")
                        .font(.system(size: 12)).foregroundStyle(Color.textDim)
                    Spacer()
                    Text("\(fmtNum(store.monthHours(month, salary: s)))h · \(fmtNum(store.monthIncome(month, salary: s))) 元")
                        .font(.system(size: 13)).foregroundStyle(.white)
                }
            }
            Divider().background(Color.white.opacity(0.1))
            HStack {
                Text("合计").font(.system(size: 13, weight: .bold)).foregroundStyle(Color.accent)
                Spacer()
                Text("\(fmtNum(store.monthHours(month)))h · \(fmtNum(store.monthWorkIncome(month))) 元")
                    .font(.system(size: 13, weight: .bold)).foregroundStyle(Color.accent)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var chartCard: some View {
        let months = DateUtil.monthKeys(endingAt: month, count: 6)
        let values: [Double] = months.map { mode == 0 ? store.monthHours($0) : store.monthIncome($0) }
        let maxV = max(values.max() ?? 0, 1)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("近 6 个月").font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                Spacer()
                Picker("", selection: $mode) {
                    Text("工时").tag(0)
                    Text("收入").tag(1)
                }
                .pickerStyle(.segmented)
                .frame(width: 140)
            }
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(Array(months.enumerated()), id: \.offset) { idx, m in
                    VStack(spacing: 4) {
                        Text(fmtNum(values[idx]))
                            .font(.system(size: 9))
                            .foregroundStyle(Color.textDim)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.accent.opacity(0.85))
                            .frame(height: max(4, CGFloat(values[idx] / maxV) * 120))
                        Text(String(m.suffix(2)) + "月")
                            .font(.system(size: 10))
                            .foregroundStyle(Color.textDim)
                    }
                    .frame(maxWidth: .infinity, alignment: .bottom)
                }
            }
            .frame(height: 160, alignment: .bottom)
        }
        .padding(14)
        .background(Color.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Salary tab (per-salary monthly totals)

struct SalaryView: View {
    @EnvironmentObject var store: WorkStore
    @State private var month = DateUtil.currentMonthKey()
    @State private var showAdd = false
    @State private var editing: Salary? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    HStack {
                        Button { month = DateUtil.addMonth(month, -1) } label: {
                            Image(systemName: "chevron.left")
                        }
                        Text(DateUtil.monthTitle(month))
                            .font(.system(size: 20, weight: .semibold))
                        Spacer()
                        Button { month = DateUtil.addMonth(month, 1) } label: {
                            Image(systemName: "chevron.right")
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 4)

                    totalCard
                    Button {
                        showAdd = true
                    } label: {
                        Text("＋ 添加薪水")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Color.accent)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.cardBg)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)

                    if store.visibleSalaries().isEmpty {
                        Text("还没有薪水，点上面的按钮添加一个。")
                            .font(.system(size: 13)).foregroundStyle(Color.textDim)
                            .padding(.top, 20)
                    }
                    ForEach(store.visibleSalaries()) { s in
                        salaryCard(s)
                    }
                }
                .padding(16)
            }
            .background(Color.appBg.ignoresSafeArea())
            .navigationTitle("薪水")
            .sheet(isPresented: $showAdd) { SalaryEditSheet(salary: nil) }
            .sheet(item: $editing) { s in SalaryEditSheet(salary: s) }
        }
    }

    private var totalCard: some View {
        let h = store.monthHours(month)
        let work = store.monthWorkIncome(month)
        let adj = store.monthAdjustNet(month)
        return VStack(alignment: .leading, spacing: 10) {
            Text("全部合计（\(DateUtil.monthTitle(month))）")
                .font(.system(size: 12)).foregroundStyle(Color.textDim)
            HStack(spacing: 0) {
                summaryCol("总工时", fmtNum(h) + "h")
                summaryCol("工时收入", fmtNum(work) + "元")
                summaryCol("补贴+扣款", fmtSigned(adj) + "元")
                summaryCol("总收入", fmtNum(work + adj) + "元")
            }
        }
        .padding(14)
        .background(
            LinearGradient(colors: [Color(hex: 0x22D07A), Color(hex: 0x0E8A4C)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func summaryCol(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.system(size: 11)).foregroundStyle(.white.opacity(0.85))
            Text(value).font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
    }

    private func salaryCard(_ s: Salary) -> some View {
        let h = store.monthHours(month, salary: s)
        let inc = store.monthIncome(month, salary: s)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(s.name)
                        .font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
                    Text("时薪 \(fmtNum(s.hourlyRate)) 元/小时")
                        .font(.system(size: 12)).foregroundStyle(Color.textDim)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text("\(fmtNum(inc)) 元")
                        .font(.system(size: 16, weight: .semibold)).foregroundStyle(.white)
                    Text("\(fmtNum(h)) 小时")
                        .font(.system(size: 12)).foregroundStyle(Color.textDim)
                }
            }
            Button {
                editing = s
            } label: {
                Text("修改名称/时薪")
                    .font(.system(size: 12)).foregroundStyle(Color.accent)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct SalaryEditSheet: View {
    @EnvironmentObject var store: WorkStore
    @Environment(\.dismiss) var dismiss
    let salary: Salary?

    @State private var name = ""
    @State private var rateText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("薪水") {
                    TextField("名称（如：A公司）", text: $name)
                    HStack {
                        Text("时薪")
                        TextField("20", text: $rateText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                        Text("元/时").foregroundStyle(.secondary)
                    }
                    Text("修改时薪后，这个薪水已记录的工时也会按新时薪重新计算。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section {
                    Button("保存") { save() }
                        .frame(maxWidth: .infinity)
                        .bold()
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.appBg)
            .navigationTitle(salary == nil ? "添加薪水" : "修改薪水")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
            .onAppear {
                if let s = salary {
                    name = s.name
                    rateText = fmtNum(s.hourlyRate)
                }
            }
        }
    }

    private func save() {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let r = Double(rateText) ?? -1
        if n.isEmpty || r < 0 { return }
        if let s = salary {
            store.updateSalary(id: s.id, name: n, rate: r)
        } else {
            store.addSalary(name: n, rate: r)
        }
        dismiss()
    }
}

// MARK: - Adjustments

struct AdjustmentListView: View {
    @EnvironmentObject var store: WorkStore
    @State private var showAdd = false
    @State private var addKind: AdjustKind = .bonus
    @State private var addDay = DateUtil.todayKey()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if store.adjustments.isEmpty {
                        Text("还没有补贴或扣款记录")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.textDim)
                            .padding(.top, 40)
                    }
                    ForEach(store.allMonths(), id: \.self) { m in
                        adjustmentMonth(m)
                    }
                }
                .padding(16)
            }
            .background(Color.appBg.ignoresSafeArea())
            .navigationTitle("补扣")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("添加补贴") {
                            addKind = .bonus
                            addDay = DateUtil.todayKey()
                            showAdd = true
                        }
                        Button("添加扣款") {
                            addKind = .deduction
                            addDay = DateUtil.todayKey()
                            showAdd = true
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAdd) {
                AdjustmentSheet(day: addDay, kind: addKind)
            }
        }
    }

    private func adjustmentMonth(_ m: String) -> some View {
        let list = store.adjustments
            .filter { $0.day.hasPrefix(m) }
            .sorted { $0.day > $1.day }
        return Group {
            if !list.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(DateUtil.monthTitle(m))
                            .font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                        Spacer()
                        Text("补贴 \(fmtNum(store.monthBonus(m))) · 扣款 \(fmtNum(store.monthDeduction(m)))")
                            .font(.system(size: 11)).foregroundStyle(Color.textDim)
                    }
                    ForEach(list) { a in
                        HStack {
                            Text(a.day).font(.system(size: 12)).foregroundStyle(Color.textDim)
                            Text(a.kind.rawValue).font(.system(size: 12))
                                .foregroundStyle(a.kind == .bonus ? Color.accent : Color.red)
                            if !a.note.isEmpty {
                                Text(a.note).font(.system(size: 12)).foregroundStyle(Color.textDim)
                            }
                            Spacer()
                            Text((a.kind == .bonus ? "+" : "-") + fmtNum(a.amount) + " 元")
                                .font(.system(size: 13, weight: .medium)).foregroundStyle(.white)
                            Button {
                                store.deleteAdjustment(id: a.id)
                            } label: {
                                Image(systemName: "trash").foregroundStyle(Color.textDim)
                            }
                        }
                        .padding(.vertical, 3)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.cardBg)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }
}

// MARK: - Profile / settings

struct ProfileView: View {
    @EnvironmentObject var store: WorkStore
    @State private var showImporter = false
    @State private var showClearConfirm = false
    @State private var importMessage = ""
    @State private var newQuickName = ""
    @State private var newQuickHours = ""
    @State private var showAddSalary = false
    @State private var editingSalary: Salary? = nil
    @State private var deleteBlocked = false

    var body: some View {
        NavigationStack {
            Form {
                Section("薪水管理") {
                    ForEach(store.settings.salaries) { s in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.name)
                                Text("\(fmtNum(s.hourlyRate)) 元/时" + (s.hidden ? " · 已隐藏" : ""))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("改") { editingSalary = s }
                                .buttonStyle(.borderless)
                            Button(s.hidden ? "显示" : "隐藏") {
                                store.toggleSalaryHidden(id: s.id)
                            }
                            .buttonStyle(.borderless)
                            Button(role: .destructive) {
                                requestDelete(s)
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                    Button("添加薪水") { showAddSalary = true }
                }

                Section("计薪") {
                    Stepper("默认休息 \(store.settings.defaultBreakMinutes) 分钟",
                            value: Binding(
                                get: { store.settings.defaultBreakMinutes },
                                set: { store.settings.defaultBreakMinutes = $0; store.save() }
                            ), in: 0...240, step: 15)
                }

                Section("快捷打卡") {
                    ForEach(store.settings.quickPunches) { q in
                        HStack {
                            Text(q.name)
                            Spacer()
                            Text("\(fmtNum(q.hours)) 小时").foregroundStyle(Color.textDim)
                        }
                    }
                    .onDelete { idx in
                        store.settings.quickPunches.remove(atOffsets: idx)
                        store.save()
                    }
                    HStack {
                        TextField("名称", text: $newQuickName)
                        TextField("小时", text: $newQuickHours)
                            .keyboardType(.decimalPad)
                            .frame(width: 70)
                        Button("加") {
                            let h = Double(newQuickHours) ?? 0
                            if h > 0 && !newQuickName.isEmpty {
                                store.settings.quickPunches.append(QuickPunch(name: newQuickName, hours: h))
                                newQuickName = ""
                                newQuickHours = ""
                                store.save()
                            }
                        }
                    }
                }

                Section("数据（只存在这台手机）") {
                    ShareLink(item: store.dataFileURL) {
                        Label("导出备份文件", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        showImporter = true
                    } label: {
                        Label("导入备份文件", systemImage: "square.and.arrow.down")
                    }
                    Button(role: .destructive) {
                        showClearConfirm = true
                    } label: {
                        Label("清空所有数据", systemImage: "trash")
                    }
                    if !importMessage.isEmpty {
                        Text(importMessage).font(.footnote).foregroundStyle(Color.textDim)
                    }
                }

                Section("关于") {
                    HStack {
                        Text("版本")
                        Spacer()
                        Text("1.1").foregroundStyle(.secondary)
                    }
                    Text("不同公司/岗位在这里分别添加薪水、设置时薪；打卡时选择对应薪水。数据保存在本机 Documents/workhours.json，卸载会丢失，请定期导出备份。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.appBg)
            .navigationTitle("我的")
            .onAppear {
                _ = store.exportData()
            }
            .sheet(isPresented: $showAddSalary) { SalaryEditSheet(salary: nil) }
            .sheet(item: $editingSalary) { s in SalaryEditSheet(salary: s) }
            .alert("不能删除", isPresented: $deleteBlocked) {
                Button("知道了", role: .cancel) {}
            } message: {
                Text("这个薪水已经有工时记录了，不能删；可以点“隐藏”。至少要保留一个薪水。")
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
                switch result {
                case .success(let url):
                    let ok = url.startAccessingSecurityScopedResource()
                    defer { if ok { url.stopAccessingSecurityScopedResource() } }
                    if let data = try? Data(contentsOf: url), store.importData(data) {
                        importMessage = "导入成功"
                    } else {
                        importMessage = "导入失败：文件格式不对"
                    }
                case .failure:
                    importMessage = "导入取消或失败"
                }
            }
            .confirmationDialog("确定清空所有数据？", isPresented: $showClearConfirm, titleVisibility: .visible) {
                Button("清空", role: .destructive) { store.clearAll() }
                Button("取消", role: .cancel) {}
            }
        }
    }

    private func requestDelete(_ s: Salary) {
        if store.entries.contains(where: { $0.salaryId == s.id }) {
            deleteBlocked = true
            return
        }
        if store.settings.salaries.count <= 1 {
            deleteBlocked = true
            return
        }
        store.deleteSalary(id: s.id)
    }
}
