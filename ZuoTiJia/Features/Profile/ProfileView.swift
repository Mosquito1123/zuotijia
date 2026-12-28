import SwiftUI
import UIKit
import ZuoTiJiaCore

struct ProfileView: View {
    @Environment(AppModel.self) private var app

    @AppStorage("reminder.enabled") private var reminderEnabled = false
    @AppStorage("reminder.hour") private var reminderHour = 7
    @AppStorage("reminder.minute") private var reminderMinute = 30

    @State private var showEditProfile = false
    @State private var pendingAction: DataAction?
    @State private var exportFile: ExportFile?
    @State private var showNotificationDenied = false
    @State private var showExportFailed = false

    private enum DataAction: String, Identifiable {
        case loadDemo
        case clearLearning
        case resetAll

        var id: String { rawValue }

        var title: String {
            switch self {
            case .loadDemo: "载入演示数据？"
            case .clearLearning: "清空学习记录？"
            case .resetAll: "重置全部数据？"
            }
        }

        var message: String {
            switch self {
            case .loadDemo:
                "会清空当前的学习记录并载入一组近 7 天的演示数据，用来快速体验完整闭环。学习档案和 AI 配置不会改变。"
            case .clearLearning:
                "会删除全部作答记录、错题、作业清单和 AI 对话，保留年级、学习目标、AI 配置和提醒设置。此操作无法撤销。"
            case .resetAll:
                "会清空全部学习数据、学习档案、AI 配置（含钥匙串中的 API Key）和提醒设置，并回到首次使用的引导页。此操作无法撤销。"
            }
        }

        var confirmTitle: String {
            switch self {
            case .loadDemo: "载入演示数据"
            case .clearLearning: "清空学习记录"
            case .resetAll: "重置全部数据"
            }
        }
    }

    private struct ExportFile: Identifiable {
        let id = UUID()
        let url: URL
    }

    private var snapshot: ProfileSnapshot {
        app.store.profileSnapshot
    }

    private var report: WeeklyReport {
        app.store.weeklyReport()
    }

    private var masteredCount: Int {
        app.store.progress.filter { $0.status == .mastered }.count
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        header
                        profileCard
                        statsRow
                        studySection
                        aiSection
                        reminderSection
                        dataSection
                        resetButton
                        footer
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 8)
                    .padding(.bottom, 36)
                }
                .scrollIndicators(.hidden)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showEditProfile) {
                EditProfileSheet(profile: snapshot)
            }
            .sheet(item: $exportFile) { file in
                ShareSheet(items: [file.url])
                    .presentationDetents([.medium, .large])
            }
            .confirmationDialog(
                pendingAction?.title ?? "",
                isPresented: Binding(
                    get: { pendingAction != nil },
                    set: { if !$0 { pendingAction = nil } }
                ),
                titleVisibility: .visible,
                presenting: pendingAction
            ) { action in
                Button(action.confirmTitle, role: .destructive) {
                    perform(action)
                }
                Button("取消", role: .cancel) {}
            } message: { action in
                Text(action.message)
            }
            .alert("通知权限没有开启", isPresented: $showNotificationDenied) {
                Button("去设置") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("暂不开启", role: .cancel) {}
            } message: {
                Text("开启通知权限后，做题家才能每天按时提醒你。你也可以继续使用，不受影响。")
            }
            .alert("导出失败", isPresented: $showExportFailed) {
                Button("好", role: .cancel) {}
            } message: {
                Text("本次没有生成导出文件，请稍后再试。")
            }
        }
    }

    // MARK: - Header & profile

    private var header: some View {
        HStack(alignment: .bottom, spacing: 12) {
            Text("我的")
                .font(.display(.largeTitle, weight: .bold))
                .foregroundStyle(AppTheme.ink)
            Spacer()
            HStack(spacing: 5) {
                Image(systemName: "lock")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(AppTheme.brand)
                Text("数据只在本机")
                    .font(.app(.caption, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            .padding(.bottom, 6)
            .accessibilityElement(children: .combine)
        }
        .padding(.top, 2)
    }

    private var profileCard: some View {
        HStack(alignment: .center, spacing: 14) {
            BrandMark(size: 54)
            VStack(alignment: .leading, spacing: 5) {
                Text(snapshot.displayName)
                    .font(.display(.title2, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .accessibilityIdentifier("profile.name")
                Text("\(snapshot.gradeName) · \(snapshot.stageName) · 每日 \(snapshot.dailyGoalMinutes) 分钟")
                    .font(.app(.footnote, weight: .medium))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text("优先学科：\(snapshot.preferredSubjects.map(\.shortName).joined(separator: "、"))")
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            IconButton(icon: "pencil", accessibilityLabel: "编辑学习档案", tint: AppTheme.brand, size: 44) {
                showEditProfile = true
            }
            .accessibilityIdentifier("profile.edit")
        }
        .surfaceCard(padding: 16, radius: 16, shadow: false)
    }

    private var statsRow: some View {
        HStack(spacing: 0) {
            StatCell(value: "\(report.streakDays)", label: "连续学习", unit: "天")
            Hairline(vertical: true).frame(height: 34).padding(.horizontal, 10)
            StatCell(value: "\(app.store.attempts.count)", label: "累计练习", unit: "题")
            Hairline(vertical: true).frame(height: 34).padding(.horizontal, 10)
            StatCell(value: "\(masteredCount)", label: "已掌握错题", unit: "道")
        }
        .surfaceCard(padding: 14, radius: 14, shadow: false)
    }

    // MARK: - Sections

    private var studySection: some View {
        sectionCard(title: "学习与报告") {
            NavigationLink {
                ReportView()
            } label: {
                SettingsRowLabel(icon: "chart.bar.xaxis", tint: AppTheme.sunInk, soft: AppTheme.sunSoft, title: "学习报告", subtitle: "正确率、学习节奏与错因分布")
            }
            .buttonStyle(PressableStyle(scale: 0.99))
            .accessibilityIdentifier("profile.report")
            rowDivider
            NavigationLink {
                ParentReportView()
            } label: {
                SettingsRowLabel(icon: "person.2", tint: AppTheme.sky, soft: AppTheme.skySoft, title: "家长周报", subtitle: "一页看懂本周学习情况，方便分享")
            }
            .buttonStyle(PressableStyle(scale: 0.99))
            .accessibilityIdentifier("profile.parentReport")
            rowDivider
            Button {
                showEditProfile = true
            } label: {
                SettingsRowLabel(icon: "slider.horizontal.3", tint: AppTheme.brand, soft: AppTheme.brandSoft, title: "学习档案", subtitle: "\(snapshot.gradeName) · 每日 \(snapshot.dailyGoalMinutes) 分钟 · \(snapshot.preferredSubjects.count) 个学科")
            }
            .buttonStyle(PressableStyle(scale: 0.99))
            .accessibilityIdentifier("profile.editRow")
        }
    }

    private var aiSection: some View {
        sectionCard(title: "AI 老师") {
            NavigationLink {
                AIConfigurationView()
            } label: {
                SettingsRowLabel(
                    icon: "sparkles",
                    tint: app.isAIConnected ? AppTheme.brand : AppTheme.sunInk,
                    soft: app.isAIConnected ? AppTheme.brandSoft : AppTheme.sunSoft,
                    title: "AI 老师设置",
                    subtitle: app.isAIConnected
                        ? "\(app.aiModeLabel) · 点击测试、修改或断开"
                        : "本地引导模式 · 连接 DeepSeek 或自己的代理",
                    trailing: app.isAIConnected ? "已连接" : "本地"
                )
            }
            .buttonStyle(PressableStyle(scale: 0.99))
            .accessibilityIdentifier("profile.aiSettings")
        }
    }

    private var reminderSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Eyebrow(text: "学习提醒")
                .padding(.leading, 2)
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    iconTile(icon: "bell", tint: AppTheme.sunInk, soft: AppTheme.sunSoft)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("每日学习提醒")
                            .font(.app(.subheadline, weight: .semibold))
                            .foregroundStyle(AppTheme.ink)
                        Text("到点提醒一次，不催促、不打扰")
                            .font(.app(.caption))
                            .foregroundStyle(AppTheme.inkSecondary)
                    }
                    Spacer(minLength: 8)
                    Toggle("", isOn: reminderToggleBinding)
                        .labelsHidden()
                        .tint(AppTheme.brand)
                        .accessibilityLabel("每日学习提醒")
                        .accessibilityIdentifier("profile.reminderToggle")
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)

                if reminderEnabled {
                    Hairline().padding(.leading, 60)
                    HStack(spacing: 12) {
                        Image(systemName: "clock")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .frame(width: 36)
                        Text("提醒时间")
                            .font(.app(.subheadline, weight: .medium))
                            .foregroundStyle(AppTheme.ink)
                        Spacer(minLength: 8)
                        DatePicker("提醒时间", selection: reminderTimeBinding, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                            .environment(\.locale, AppFormat.locale)
                            .accessibilityIdentifier("profile.reminderTime")
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                }
            }
            .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(AppTheme.stroke, lineWidth: 1))
        }
    }

    private var dataSection: some View {
        sectionCard(title: "数据与隐私") {
            Button {
                exportData()
            } label: {
                SettingsRowLabel(icon: "square.and.arrow.up", tint: AppTheme.brand, soft: AppTheme.brandSoft, title: "导出学习数据", subtitle: "生成 JSON 文件，不包含 API Key")
            }
            .buttonStyle(PressableStyle(scale: 0.99))
            .accessibilityIdentifier("profile.export")
            rowDivider
            Button {
                pendingAction = .loadDemo
            } label: {
                SettingsRowLabel(icon: "tray.and.arrow.down", tint: AppTheme.sunInk, soft: AppTheme.sunSoft, title: "载入演示数据", subtitle: "生成近 7 天的学习记录，快速体验完整闭环")
            }
            .buttonStyle(PressableStyle(scale: 0.99))
            .accessibilityIdentifier("profile.loadDemo")
            rowDivider
            Button {
                pendingAction = .clearLearning
            } label: {
                SettingsRowLabel(icon: "trash", tint: AppTheme.coral, soft: AppTheme.coralSoft, title: "清空学习记录", subtitle: "保留档案与设置，删除作答、错题与对话")
            }
            .buttonStyle(PressableStyle(scale: 0.99))
            .accessibilityIdentifier("profile.clearLearning")
            rowDivider
            NavigationLink {
                PrivacyView()
            } label: {
                SettingsRowLabel(icon: "lock.shield", tint: AppTheme.sky, soft: AppTheme.skySoft, title: "隐私与数据说明", subtitle: "数据存在哪里、AI 会收到什么、如何删除")
            }
            .buttonStyle(PressableStyle(scale: 0.99))
            .accessibilityIdentifier("profile.privacy")
            rowDivider
            NavigationLink {
                TermsView()
            } label: {
                SettingsRowLabel(icon: "doc.text", tint: AppTheme.sky, soft: AppTheme.skySoft, title: "使用条款", subtitle: "服务边界、AI 内容说明与未成年人使用")
            }
            .buttonStyle(PressableStyle(scale: 0.99))
            .accessibilityIdentifier("profile.terms")
            rowDivider
            NavigationLink {
                AboutView()
            } label: {
                SettingsRowLabel(icon: "info.circle", tint: AppTheme.inkSecondary, soft: AppTheme.canvas, title: "关于做题家", subtitle: "版本、设计理念与致谢")
            }
            .buttonStyle(PressableStyle(scale: 0.99))
            .accessibilityIdentifier("profile.about")
            rowDivider
            Link(destination: URL(string: "https://github.com/Mosquito1123/zuotijia/issues")!) {
                SettingsRowLabel(icon: "envelope", tint: AppTheme.brand, soft: AppTheme.brandSoft, title: "意见与反馈", subtitle: "遇到问题或有建议，欢迎留言；我们不会要求你提供学习数据")
            }
            .buttonStyle(PressableStyle(scale: 0.99))
            .accessibilityIdentifier("profile.feedback")
        }
    }

    private var resetButton: some View {
        Button {
            pendingAction = .resetAll
        } label: {
            Text("重置全部数据并重新开始")
                .font(.app(.footnote, weight: .semibold))
                .foregroundStyle(AppTheme.coral)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.97))
        .accessibilityIdentifier("profile.resetAll")
    }

    private var footer: some View {
        VStack(spacing: 4) {
            Text("做题家 v1.0.0")
                .font(.app(.caption, weight: .semibold))
                .foregroundStyle(AppTheme.inkSecondary)
            Text("把不会的，练成会的。")
                .font(.display(.caption, weight: .medium))
                .foregroundStyle(AppTheme.inkSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 2)
    }

    private func sectionCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Eyebrow(text: title)
                .padding(.leading, 2)
            VStack(spacing: 0) {
                content()
            }
            .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(AppTheme.stroke, lineWidth: 1))
        }
    }

    private var rowDivider: some View {
        Hairline().padding(.leading, 58)
    }

    private func iconTile(icon: String, tint: Color, soft: Color) -> some View {
        Image(systemName: icon)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: 34, height: 34)
            .background(soft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    // MARK: - Reminder bindings

    private var reminderToggleBinding: Binding<Bool> {
        Binding(
            get: { reminderEnabled },
            set: { newValue in
                Task { await updateReminder(enabled: newValue) }
            }
        )
    }

    private var reminderTimeBinding: Binding<Date> {
        Binding(
            get: {
                let calendar = Calendar.current
                return calendar.date(bySettingHour: reminderHour, minute: reminderMinute, second: 0, of: Date()) ?? Date()
            },
            set: { newValue in
                let components = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                reminderHour = components.hour ?? 7
                reminderMinute = components.minute ?? 30
                if reminderEnabled {
                    let hour = reminderHour
                    let minute = reminderMinute
                    Task { await NotificationService.scheduleDaily(hour: hour, minute: minute) }
                }
            }
        )
    }

    @MainActor
    private func updateReminder(enabled: Bool) async {
        if enabled {
            let granted = await NotificationService.requestAuthorization()
            if granted {
                reminderEnabled = true
                await NotificationService.scheduleDaily(hour: reminderHour, minute: reminderMinute)
            } else {
                reminderEnabled = false
                showNotificationDenied = true
            }
        } else {
            reminderEnabled = false
            NotificationService.cancelDaily()
        }
    }

    // MARK: - Data actions

    private func perform(_ action: DataAction) {
        switch action {
        case .loadDemo:
            app.loadDemoData()
            app.router.selectedTab = .home
        case .clearLearning:
            app.store.clearLearningData()
        case .resetAll:
            NotificationService.cancelDaily()
            reminderEnabled = false
            app.speech.stop()
            app.aiSettings.clear()
            app.store.resetAll()
        }
    }

    private func exportData() {
        guard let data = app.store.makeExportData() else {
            showExportFailed = true
            return
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmm"
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("zuotijia-export-\(formatter.string(from: Date())).json")
        do {
            try data.write(to: url, options: .atomic)
            exportFile = ExportFile(url: url)
        } catch {
            showExportFailed = true
        }
    }
}

// MARK: - Settings row

private struct SettingsRowLabel: View {
    let icon: String
    let tint: Color
    let soft: Color
    let title: String
    let subtitle: String
    var trailing: String?

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(soft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                Text(subtitle)
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 6)
            if let trailing {
                Text(trailing)
                    .font(.app(.caption, weight: .semibold))
                    .foregroundStyle(AppTheme.brand)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(AppTheme.inkTertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

// MARK: - Share sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Edit profile

struct EditProfileSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    @State private var displayName: String
    @State private var grade: Int
    @State private var dailyGoal: Int
    @State private var selectedSubjects: Set<Subject>
    @FocusState private var nameFocused: Bool

    private let goals = [10, 15, 20, 30, 45, 60]

    init(profile: ProfileSnapshot) {
        _displayName = State(initialValue: profile.displayName)
        _grade = State(initialValue: profile.grade)
        _dailyGoal = State(initialValue: profile.dailyGoalMinutes)
        _selectedSubjects = State(initialValue: Set(profile.preferredSubjects))
    }

    var body: some View {
        ZStack {
            AppBackground()
            VStack(spacing: 0) {
                TopBar(
                    title: "学习档案",
                    subtitle: "让题目难度和计划更适合你",
                    leadingIcon: "xmark",
                    leadingLabel: "关闭",
                    onLeading: { dismiss() }
                )
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        VStack(alignment: .leading, spacing: 8) {
                            fieldLabel("怎么称呼你")
                            TextField("同学", text: $displayName)
                                .font(.app(.body, weight: .medium))
                                .foregroundStyle(AppTheme.ink)
                                .focused($nameFocused)
                                .submitLabel(.done)
                                .padding(.horizontal, 14)
                                .frame(height: 50)
                                .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(nameFocused ? AppTheme.brand : AppTheme.stroke, lineWidth: nameFocused ? 1.5 : 1))
                                .accessibilityIdentifier("edit.name")
                            Text("最多 16 个字，只保存在本机。")
                                .font(.app(.caption))
                                .foregroundStyle(AppTheme.inkSecondary)
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            fieldLabel("年级")
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                                ForEach(1...12, id: \.self) { value in
                                    Button {
                                        grade = value
                                    } label: {
                                        Text(AppFormat.gradeLabel(value))
                                            .font(.app(.subheadline, weight: .semibold))
                                            .foregroundStyle(grade == value ? AppTheme.onInk : AppTheme.ink)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 44)
                                            .background(grade == value ? AppTheme.inkFill : AppTheme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(grade == value ? Color.clear : AppTheme.stroke, lineWidth: 1))
                                    }
                                    .buttonStyle(PressableStyle(scale: 0.96))
                                    .accessibilityAddTraits(grade == value ? .isSelected : [])
                                    .accessibilityIdentifier("edit.grade.\(value)")
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            fieldLabel("每日学习目标")
                            FlowLayout(spacing: 8, lineSpacing: 8) {
                                ForEach(goals, id: \.self) { goal in
                                    Button {
                                        dailyGoal = goal
                                    } label: {
                                        Text("\(goal) 分钟")
                                            .font(.app(.subheadline, weight: .semibold))
                                            .foregroundStyle(dailyGoal == goal ? AppTheme.onInk : AppTheme.ink)
                                            .padding(.horizontal, 14)
                                            .frame(height: 44)
                                            .background(dailyGoal == goal ? AppTheme.inkFill : AppTheme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(dailyGoal == goal ? Color.clear : AppTheme.stroke, lineWidth: 1))
                                    }
                                    .buttonStyle(PressableStyle(scale: 0.96))
                                    .accessibilityAddTraits(dailyGoal == goal ? .isSelected : [])
                                    .accessibilityIdentifier("edit.goal.\(goal)")
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            fieldLabel("优先学科（至少选 1 个）")
                            FlowLayout(spacing: 8, lineSpacing: 8) {
                                ForEach(Subject.allCases) { subject in
                                    SelectableChip(
                                        title: subject.displayName,
                                        icon: subject.symbolName,
                                        isSelected: selectedSubjects.contains(subject),
                                        testID: "edit.subject.\(subject.rawValue)"
                                    ) {
                                        withAnimation(.snappy(duration: 0.2)) {
                                            if selectedSubjects.contains(subject) {
                                                selectedSubjects.remove(subject)
                                            } else {
                                                selectedSubjects.insert(subject)
                                            }
                                        }
                                    }
                                }
                            }
                            Text("内置题库覆盖小学到初中全科；连接 AI 老师后，任意题目都能拍照搜题。")
                                .font(.app(.caption))
                                .foregroundStyle(AppTheme.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        PrimaryButton("保存修改", icon: "checkmark", isEnabled: !selectedSubjects.isEmpty, testID: "edit.save") {
                            let subjects = Subject.allCases.filter { selectedSubjects.contains($0) }
                            app.store.updateProfile(
                                displayName: displayName,
                                grade: grade,
                                dailyGoalMinutes: dailyGoal,
                                preferredSubjects: subjects.isEmpty ? Subject.defaultSelection : subjects
                            )
                            dismiss()
                        }
                        .padding(.top, 2)
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 6)
                    .padding(.bottom, 32)
                }
                .scrollIndicators(.hidden)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.app(.subheadline, weight: .semibold))
            .foregroundStyle(AppTheme.ink)
    }
}
