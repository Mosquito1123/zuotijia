import SwiftUI
import UIKit
import ZuoTiJiaCore

struct HomeView: View {
    @Environment(AppModel.self) private var app
    @State private var showAddTask = false
    @State private var showReport = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 26) {
                        header
                        heroCard
                        quickActions
                        todayPlanSection
                        homeworkSection
                        weeklyTeaser
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 10)
                    .padding(.bottom, 36)
                }
                .scrollIndicators(.hidden)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showReport) {
                ReportView()
            }
            .sheet(isPresented: $showAddTask) {
                AddTaskSheet()
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Eyebrow(text: "\(AppFormat.shortDate(Date())) · \(app.store.profileSnapshot.gradeName)")
                Text("\(AppFormat.greeting())，\(app.store.profileSnapshot.displayName)")
                    .font(.display(.largeTitle, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .accessibilityIdentifier("home.greeting")
            }
            Spacer(minLength: 8)
            Button {
                app.router.selectedTab = .profile
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(app.isAIConnected ? AppTheme.brand : AppTheme.sun)
                        .frame(width: 7, height: 7)
                    Text(app.isAIConnected ? "AI 已连接" : "本地引导")
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .frame(height: 44)
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(AppTheme.stroke, lineWidth: 1)
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.95))
            .accessibilityLabel("当前模式：\(app.aiModeLabel)。前往 AI 设置")
            .accessibilityIdentifier("home.aiStatus")
        }
    }

    // MARK: - Hero

    private var plan: DailyPlan {
        app.store.dailyPlan()
    }

    private var todayAttempts: [Attempt] {
        app.store.attemptsToday()
    }

    private var todayMinutes: Int {
        let seconds = todayAttempts.reduce(0.0) { $0 + $1.durationSeconds }
        return seconds <= 0 ? 0 : max(1, Int((seconds / 60.0).rounded()))
    }

    private var planComplete: Bool {
        app.isTodayPlanComplete
    }

    private var heroCard: some View {
        let currentPlan = plan
        let minutes = todayMinutes
        let ratio = Double(minutes) / Double(max(1, currentPlan.targetMinutes))
        let complete = planComplete
        return ZStack(alignment: .topLeading) {
            AppTheme.heroGradient
            HeroContours()
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: complete ? "checkmark.seal.fill" : "pencil.line")
                                .font(.system(size: 11, weight: .bold))
                            Text(complete ? "今日计划已完成" : "今日专注")
                                .font(.app(.caption, weight: .semibold))
                                .tracking(0.8)
                        }
                        .foregroundStyle(.white.opacity(0.92))

                        Text(complete ? "今天的小目标，\n已经完成了。" : currentPlan.headline)
                            .font(.display(.title, weight: .bold))
                            .foregroundStyle(.white)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("home.planHeadline")
                    }
                    Spacer(minLength: 4)
                    ProgressRing(
                        progress: complete ? 1 : min(max(ratio, 0), 1),
                        size: 76,
                        lineWidth: 6,
                        tint: AppTheme.highlighter,
                        trackColor: Color.white.opacity(0.16)
                    ) {
                        VStack(spacing: 0) {
                            Text("\(min(minutes, 999))")
                                .font(.display(.title2, weight: .bold))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                            Text("/ \(currentPlan.targetMinutes) 分")
                                .font(.app(.caption2, weight: .medium))
                                .foregroundStyle(.white.opacity(0.9))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                    }
                    .accessibilityLabel("今日已专注 \(minutes) 分钟，目标 \(currentPlan.targetMinutes) 分钟")
                }

                Text(complete ? "今天的题都练过了。可以再练一组新题，或者去错题本看看掌握情况。" : currentPlan.reason)
                    .font(.app(.subheadline))
                    .foregroundStyle(.white.opacity(0.84))
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("home.planReason")

                HStack(spacing: 0) {
                    heroStat(value: "\(currentPlan.reviewCount)", label: "到期复习")
                    heroDivider
                    heroStat(value: "\(currentPlan.practiceCount)", label: "巩固练习")
                    heroDivider
                    heroStat(value: "约 \(max(currentPlan.estimatedMinutes, 1)) 分钟", label: "预计用时")
                }

                PrimaryButton(
                    complete ? "再练一组" : "开始今日学习",
                    icon: complete ? "arrow.clockwise" : "play.fill",
                    kind: .hero,
                    testID: "home.startPlan"
                ) {
                    if complete {
                        app.launchExtraPractice()
                    } else {
                        app.launchTodayPlan()
                    }
                }
                .padding(.top, 2)
            }
            .padding(20)
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: AppTheme.shadow.opacity(0.18), radius: 14, x: 0, y: 8)
        .accessibilityElement(children: .contain)
    }

    private func heroStat(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.display(.subheadline, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.app(.caption2, weight: .medium))
                .foregroundStyle(.white.opacity(0.88))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var heroDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.16))
            .frame(width: 1, height: 28)
            .padding(.horizontal, 8)
    }

    // MARK: - Quick actions

    private var quickActions: some View {
        HStack(spacing: 10) {
            QuickActionButton(title: "拍照答疑", icon: "viewfinder", tint: AppTheme.brand, soft: AppTheme.brandSoft, testID: "home.tutor") {
                app.startTutor()
            }
            QuickActionButton(title: "检查作业", icon: "checklist", tint: AppTheme.sky, soft: AppTheme.skySoft, testID: "home.homework") {
                app.startHomework()
            }
            QuickActionButton(title: "学习报告", icon: "chart.bar.xaxis", tint: AppTheme.sunInk, soft: AppTheme.sunSoft, testID: "home.report") {
                showReport = true
            }
        }
    }

    // MARK: - Today plan

    private var todayPlanSection: some View {
        let currentPlan = plan
        let complete = planComplete
        return VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                title: "今日计划",
                subtitle: complete ? "已完成 · 保持节奏，明天见" : "共 \(currentPlan.totalQuestions) 道题，约 \(max(currentPlan.estimatedMinutes, 1)) 分钟",
                actionTitle: "错题本",
                action: { app.router.selectedTab = .mistakes }
            )

            VStack(spacing: 0) {
                if complete {
                    HStack(alignment: .center, spacing: 14) {
                        CorrectionStamp(text: "已完成", tint: AppTheme.success, background: AppTheme.successSoft)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("今天的计划都完成了")
                                .font(.display(.headline, weight: .bold))
                                .foregroundStyle(AppTheme.ink)
                            Text("复习过的错题已经按间隔排进下一次计划。想多练一会儿，可以点「再练一组」。")
                                .font(.app(.footnote))
                                .foregroundStyle(AppTheme.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(18)
                    .accessibilityIdentifier("home.planComplete")
                } else {
                    if currentPlan.reviewCount > 0 {
                        PlanRowButton(
                            number: "01",
                            icon: "arrow.triangle.2.circlepath",
                            tint: AppTheme.sunInk,
                            title: "到期复习",
                            subtitle: "\(currentPlan.reviewCount) 道错题到复习时间了，先捡回来",
                            trailing: "去复习",
                            testID: "home.reviewRow"
                        ) {
                            app.launchReview()
                        }
                        if currentPlan.practiceCount > 0 {
                            Hairline().padding(.leading, 64)
                        }
                    }
                    if currentPlan.practiceCount > 0 {
                        PlanRowButton(
                            number: "02",
                            icon: currentPlan.focusSubject.symbolName,
                            tint: currentPlan.focusSubject.tint,
                            title: "\(currentPlan.focusSubject.displayName) · 巩固练习",
                            subtitle: currentPlan.focusKnowledgePoints.isEmpty
                                ? "按年级推荐 \(currentPlan.practiceCount) 道题"
                                : "重点：\(currentPlan.focusKnowledgePoints.joined(separator: "、"))",
                            trailing: "开始",
                            testID: "home.practiceRow"
                        ) {
                            app.launchPracticeOnly()
                        }
                    }
                }
            }
            .surfaceCard(padding: 0, radius: 16, shadow: false)
        }
    }

    // MARK: - Homework checklist

    private var undoneTasksCount: Int {
        app.store.tasks.filter { !$0.isDone }.count
    }

    private var homeworkSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("作业清单")
                        .font(.display(.title3, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                    Text(app.store.tasks.isEmpty ? "把今天要交的作业记下来" : "\(undoneTasksCount) 项待完成 · 共 \(app.store.tasks.count) 项")
                        .font(.app(.footnote))
                        .foregroundStyle(AppTheme.inkSecondary)
                }
                Spacer()
                Button {
                    showAddTask = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .bold))
                        Text("添加")
                            .font(.app(.footnote, weight: .semibold))
                    }
                    .foregroundStyle(AppTheme.brand)
                    .padding(.horizontal, 12)
                    .frame(height: 44)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(AppTheme.brand.opacity(0.35), lineWidth: 1)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle(scale: 0.95))
                .accessibilityIdentifier("home.addTask")
            }

            VStack(spacing: 0) {
                if app.store.tasks.isEmpty {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .frame(width: 32, height: 32)
                            .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        Text("还没有手动作业。点右上角「添加」，记下要交的作业，放学后一项项划掉。")
                            .font(.app(.footnote))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(16)
                } else {
                    ForEach(Array(app.store.tasks.enumerated()), id: \.element.id) { index, task in
                        HomeworkTaskRow(task: task) {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            app.store.toggleTask(id: task.id)
                        } onDelete: {
                            app.store.deleteTask(id: task.id)
                        }
                        if index < app.store.tasks.count - 1 {
                            Hairline().padding(.leading, 60)
                        }
                    }
                }
            }
            .surfaceCard(padding: 0, radius: 16, shadow: false)
        }
    }

    // MARK: - Weekly teaser

    private var weeklyTeaser: some View {
        let report = app.store.weeklyReport()
        return NavigationLink {
            ReportView()
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow(text: "近 7 天学习报告")
                    if report.totalAttempts > 0 {
                        Text("本周正确率 \(report.accuracyPercent)%")
                            .font(.display(.title3, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                        Text("\(report.totalMinutes) 分钟 · 连续 \(report.streakDays) 天 · 掌握 \(report.masteredCount) 道错题")
                            .font(.app(.footnote))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text("你的学习轨迹，\n会从这里开始。")
                            .font(.display(.title3, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("完成第一道题后，这里会出现正确率、学习时长和薄弱点。")
                            .font(.app(.footnote))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 4)
                if report.totalAttempts > 0 {
                    MiniBars(values: report.dailyActivity.map { $0.minutes })
                        .frame(width: 74, height: 50)
                }
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(AppTheme.inkTertiary)
            }
            .surfaceCard(padding: 18, radius: 16, shadow: false)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.985))
        .accessibilityIdentifier("home.weeklyTeaser")
    }
}

// MARK: - Supporting views

private struct QuickActionButton: View {
    let title: String
    let icon: String
    let tint: Color
    let soft: Color
    let testID: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 34, height: 34)
                    .background(soft, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                Text(title)
                    .font(.app(.footnote, weight: .semibold))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(AppTheme.stroke, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.96))
        .accessibilityIdentifier(testID)
    }
}

private struct PlanRowButton: View {
    let number: String
    let icon: String
    let tint: Color
    let title: String
    let subtitle: String
    let trailing: String
    let testID: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(number)
                    .font(.display(.footnote, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.inkTertiary)
                    .frame(width: 26, alignment: .leading)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 34, height: 34)
                    .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.app(.subheadline, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text(subtitle)
                        .font(.app(.footnote))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 6)
                HStack(spacing: 2) {
                    Text(trailing)
                        .font(.app(.footnote, weight: .semibold))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                }
                .foregroundStyle(AppTheme.brand)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.985))
        .accessibilityIdentifier(testID)
    }
}

private struct HomeworkTaskRow: View {
    let task: HomeworkTaskEntity
    let onToggle: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Button(action: onToggle) {
                Image(systemName: task.isDone ? "checkmark.square.fill" : "square")
                    .font(.system(size: 21, weight: .medium))
                    .foregroundStyle(task.isDone ? AppTheme.brand : AppTheme.strokeStrong)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.9))
            .accessibilityLabel(task.isDone ? "标记为未完成：\(task.title)" : "标记为完成：\(task.title)")
            .accessibilityIdentifier("home.task.toggle.\(task.title)")

            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.app(.subheadline, weight: .semibold))
                    .foregroundStyle(task.isDone ? AppTheme.inkTertiary : AppTheme.ink)
                    .strikethrough(task.isDone, color: AppTheme.inkTertiary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                SubjectBadge(subject: task.subject)
            }
            Spacer(minLength: 4)
            Menu {
                Button(role: .destructive, action: onDelete) {
                    Label("删除这项作业", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("更多操作：\(task.title)")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }
}

private struct MiniBars: View {
    let values: [Int]

    var body: some View {
        let maxValue = max(values.max() ?? 0, 1)
        HStack(alignment: .bottom, spacing: 4) {
            ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                Rectangle()
                    .fill(index == values.count - 1 ? AppTheme.brand : AppTheme.brand.opacity(0.24))
                    .frame(maxWidth: .infinity)
                    .frame(height: max(5, 50 * CGFloat(value) / CGFloat(maxValue)))
            }
        }
        .frame(maxHeight: .infinity, alignment: .bottom)
        .accessibilityHidden(true)
    }
}

// MARK: - Add task sheet

struct AddTaskSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var subject: Subject = .math
    @FocusState private var isTitleFocused: Bool

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 8) {
                            Eyebrow(text: "作业清单")
                            Text("记下要交的作业")
                                .font(.display(.title, weight: .bold))
                                .foregroundStyle(AppTheme.ink)
                            Text("只是你本机的一张清单，不会上传，也不会假装帮你完成。")
                                .font(.app(.footnote))
                                .foregroundStyle(AppTheme.inkSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        TextField("例如：数学练习册 P32", text: $title)
                            .font(.app(.body, weight: .medium))
                            .foregroundStyle(AppTheme.ink)
                            .focused($isTitleFocused)
                            .submitLabel(.done)
                            .onSubmit { addTask() }
                            .padding(.horizontal, 14)
                            .frame(height: 52)
                            .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(isTitleFocused ? AppTheme.brand : AppTheme.stroke, lineWidth: isTitleFocused ? 1.5 : 1)
                            )
                            .accessibilityIdentifier("task.titleField")

                        VStack(alignment: .leading, spacing: 10) {
                            Text("学科")
                                .font(.app(.subheadline, weight: .semibold))
                                .foregroundStyle(AppTheme.ink)
                            FlowLayout(spacing: 8, lineSpacing: 8) {
                                ForEach(Subject.allCases) { item in
                                    SelectableChip(
                                        title: item.shortName,
                                        icon: item.symbolName,
                                        isSelected: subject == item,
                                        testID: "task.subject.\(item.rawValue)"
                                    ) {
                                        subject = item
                                    }
                                }
                            }
                        }

                        PrimaryButton("添加到今日清单", icon: "plus", isEnabled: !trimmedTitle.isEmpty, testID: "task.submit") {
                            addTask()
                        }
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 12)
                    .padding(.bottom, 24)
                }
                .scrollIndicators(.hidden)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                        .font(.app(.subheadline, weight: .semibold))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .accessibilityIdentifier("task.cancel")
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                isTitleFocused = true
            }
        }
    }

    private func addTask() {
        guard !trimmedTitle.isEmpty else { return }
        app.store.addTask(title: trimmedTitle, subject: subject)
        dismiss()
    }
}
