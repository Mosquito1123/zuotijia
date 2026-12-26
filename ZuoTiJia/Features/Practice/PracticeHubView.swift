import SwiftUI
import ZuoTiJiaCore

struct PracticeHubView: View {
    @Environment(AppModel.self) private var app

    private var plan: DailyPlan {
        app.store.dailyPlan()
    }

    private var dueCount: Int {
        app.store.dueProgress().count
    }

    private var report: WeeklyReport {
        app.store.weeklyReport()
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground(accent: AppTheme.sky)
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        header
                        todayCard
                        reviewRow
                        subjectsSection
                        tipsCard
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 8)
                    .padding(.bottom, 32)
                }
                .scrollIndicators(.hidden)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("练习")
                    .font(.app(.largeTitle, weight: .heavy))
                    .foregroundStyle(AppTheme.ink)
                Text("把不会的，练成会的。")
                    .font(.app(.subheadline, weight: .medium))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            Spacer(minLength: 8)
            if report.streakDays > 0 {
                HStack(spacing: 5) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AppTheme.sun)
                    Text("连续 \(report.streakDays) 天")
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.ink)
                }
                .padding(.horizontal, 11)
                .frame(height: 38)
                .background(AppTheme.card, in: Capsule())
                .overlay(Capsule().strokeBorder(AppTheme.stroke, lineWidth: 1))
                .accessibilityElement(children: .combine)
                .accessibilityLabel("已连续学习 \(report.streakDays) 天")
            }
        }
    }

    private var complete: Bool {
        app.isTodayPlanComplete
    }

    private var todayCard: some View {
        let currentPlan = plan
        let isComplete = complete
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: isComplete ? "checkmark.seal.fill" : "sparkles")
                            .font(.system(size: 11, weight: .bold))
                        Text(isComplete ? "今日计划已完成" : "今日练习")
                            .font(.app(.caption, weight: .semibold))
                    }
                    .foregroundStyle(isComplete ? AppTheme.brand : AppTheme.inkSecondary)
                    Text(isComplete ? "今天练得不错，\n明天继续保持。" : currentPlan.headline)
                        .font(.app(.title2, weight: .heavy))
                        .foregroundStyle(AppTheme.ink)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(currentPlan.focusSubject.softTint)
                        .frame(width: 54, height: 54)
                    Image(systemName: currentPlan.focusSubject.symbolName)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(currentPlan.focusSubject.tint)
                }
            }

            Text(isComplete ? "可以再练一组新题，或者去错题本复盘已经掌握的题。" : currentPlan.reason)
                .font(.app(.footnote))
                .foregroundStyle(AppTheme.inkSecondary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 0) {
                planStat(value: "\(currentPlan.reviewCount)", label: "到期复习")
                statDivider
                planStat(value: "\(currentPlan.practiceCount)", label: "巩固练习")
                statDivider
                planStat(value: "约 \(max(currentPlan.estimatedMinutes, 1)) 分钟", label: "预计用时")
            }

            PrimaryButton(isComplete ? "再练一组" : "开始今日练习", icon: isComplete ? "arrow.clockwise" : "play.fill", testID: "practice.startToday") {
                if isComplete {
                    app.launchExtraPractice()
                } else {
                    app.launchTodayPlan()
                }
            }
        }
        .surfaceCard(padding: 20, radius: 28, fill: AppTheme.brandSoft)
    }

    private func planStat(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.app(.subheadline, weight: .bold))
                .foregroundStyle(AppTheme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(label)
                .font(.app(.caption2, weight: .medium))
                .foregroundStyle(AppTheme.inkSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(AppTheme.strokeStrong)
            .frame(width: 1, height: 28)
            .padding(.horizontal, 8)
    }

    @ViewBuilder
    private var reviewRow: some View {
        if dueCount > 0 {
            Button {
                app.launchReview()
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(AppTheme.sunSoft)
                            .frame(width: 44, height: 44)
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(AppTheme.sunInk)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("先复习到期错题")
                            .font(.app(.subheadline, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                        Text("\(dueCount) 道到期 · 按 1、3、7、14、30 天的节奏安排")
                            .font(.app(.footnote))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 6)
                    HStack(spacing: 2) {
                        Text("去复习")
                            .font(.app(.footnote, weight: .semibold))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(AppTheme.brand)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(AppTheme.stroke.opacity(0.9), lineWidth: 1))
                .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .buttonStyle(PressableStyle(scale: 0.985))
            .accessibilityIdentifier("practice.review")
        } else {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(AppTheme.brand)
                Text("今天没有到期错题。复习过的题已经排进下一次计划。")
                    .font(.app(.footnote))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(AppTheme.card.opacity(0.7), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private var subjectsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "学科专项", subtitle: "全科目录，每个学科都配有原创示例题。")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(Subject.allCases) { subject in
                    Button {
                        app.launchSubjectPractice(subject)
                    } label: {
                        subjectCard(subject)
                    }
                    .buttonStyle(PressableStyle(scale: 0.97))
                    .accessibilityIdentifier("practice.subject.\(subject.rawValue)")
                }
            }
        }
    }

    private func subjectCard(_ subject: Subject) -> some View {
        let count = app.library.questions(for: subject).count
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                ZStack {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(subject.softTint)
                        .frame(width: 40, height: 40)
                    Image(systemName: subject.symbolName)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(subject.tint)
                }
                Spacer(minLength: 4)
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(AppTheme.inkTertiary)
                    .frame(width: 26, height: 26)
                    .background(AppTheme.canvas, in: Circle())
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(subject.displayName)
                    .font(.app(.subheadline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text("\(count) 道示例题")
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(AppTheme.stroke.opacity(0.9), lineWidth: 1))
        .shadow(color: AppTheme.shadow.opacity(0.05), radius: 10, x: 0, y: 5)
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var tipsCard: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(AppTheme.brandSoft)
                    .frame(width: 40, height: 40)
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.brand)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("怎么练更有效？")
                    .font(.app(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("先重做到期错题，再练同类题。连续答对 3 次，这道题会被标记为「已掌握」，之后按更长的间隔复习。")
                    .font(.app(.footnote))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .surfaceCard(padding: 18, radius: 24)
    }
}
