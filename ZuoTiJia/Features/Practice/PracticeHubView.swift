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
                AppBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 26) {
                        header
                        todaySheet
                        reviewRow
                        subjectsSection
                        tipsCard
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 10)
                    .padding(.bottom, 36)
                }
                .scrollIndicators(.hidden)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        PageHeader(title: "练习", subtitle: "把不会的，练成会的。") {
            if report.streakDays > 0 {
                HStack(spacing: 5) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(AppTheme.sun)
                    Text("连续 \(report.streakDays) 天")
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.ink)
                }
                .padding(.horizontal, 10)
                .frame(height: 34)
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(AppTheme.stroke, lineWidth: 1)
                )
                .accessibilityElement(children: .combine)
                .accessibilityLabel("已连续学习 \(report.streakDays) 天")
            }
        }
    }

    private var complete: Bool {
        app.isTodayPlanComplete
    }

    /// 今日练习单：像一张从练习册上撕下来的任务页。
    private var todaySheet: some View {
        let currentPlan = plan
        let isComplete = complete
        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Eyebrow(text: isComplete ? "今日计划已完成" : "今日练习", tint: isComplete ? AppTheme.success : AppTheme.brand)
                    Text(isComplete ? "今天练得不错，\n明天继续保持。" : currentPlan.headline)
                        .font(.display(.title, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Image(systemName: currentPlan.focusSubject.symbolName)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(currentPlan.focusSubject.tint)
                    .frame(width: 50, height: 50)
                    .background(currentPlan.focusSubject.softTint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            Text(isComplete ? "可以再练一组新题，或者去错题本复盘已经掌握的题。" : currentPlan.reason)
                .font(.app(.footnote))
                .foregroundStyle(AppTheme.inkSecondary)
                .lineSpacing(2.5)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 0) {
                StatCell(value: "\(currentPlan.reviewCount)", label: "到期复习")
                Hairline(vertical: true).frame(height: 32).padding(.horizontal, 12)
                StatCell(value: "\(currentPlan.practiceCount)", label: "巩固练习")
                Hairline(vertical: true).frame(height: 32).padding(.horizontal, 12)
                StatCell(value: "\(max(currentPlan.estimatedMinutes, 1))", label: "预计用时", unit: "分")
            }

            PrimaryButton(isComplete ? "再练一组" : "开始今日练习", icon: isComplete ? "arrow.clockwise" : "play.fill", testID: "practice.startToday") {
                if isComplete {
                    app.launchExtraPractice()
                } else {
                    app.launchTodayPlan()
                }
            }
        }
        .surfaceCard(padding: 20, radius: 18, fill: AppTheme.card, shadow: false)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(AppTheme.brand)
                .frame(height: 4)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 18, topTrailingRadius: 18))
        }
    }

    @ViewBuilder
    private var reviewRow: some View {
        if dueCount > 0 {
            Button {
                app.launchReview()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppTheme.sunInk)
                        .frame(width: 38, height: 38)
                        .background(AppTheme.sunSoft, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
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
                .surfaceCard(padding: 14, radius: 14, shadow: false)
                .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(PressableStyle(scale: 0.985))
            .accessibilityIdentifier("practice.review")
        } else {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppTheme.success)
                    .padding(.top, 1)
                Text("今天没有到期错题。复习过的题已经排进下一次计划。")
                    .font(.app(.footnote))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(AppTheme.card.opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(AppTheme.divider, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            )
        }
    }

    private var subjectsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "学科专项", subtitle: "全科目录，内置题库覆盖小学到初中；连接 AI 老师后任意题目都能拍照搜题。")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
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
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                Image(systemName: subject.symbolName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(subject.tint)
                    .frame(width: 34, height: 34)
                    .background(subject.softTint, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Spacer(minLength: 4)
                Text(String(format: "%02d", count))
                    .font(.display(.footnote, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.inkTertiary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(subject.displayName)
                    .font(.app(.subheadline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text("\(count) 道题")
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(AppTheme.stroke, lineWidth: 1)
        )
        .overlay(alignment: .topTrailing) {
            Rectangle()
                .fill(subject.tint)
                .frame(width: 28, height: 3)
                .padding(.top, 0)
                .padding(.trailing, 14)
        }
        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var tipsCard: some View {
        VStack(spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Rectangle()
                    .fill(AppTheme.marginLine)
                    .frame(width: 3)
                VStack(alignment: .leading, spacing: 5) {
                    Text("怎么练更有效？")
                        .font(.display(.headline, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                    Text("先重做到期错题，再练同类题。连续答对 3 次，这道题会被标记为「已掌握」，之后按更长的间隔复习。遇到不会的新题，随时拍照搜题。")
                        .font(.app(.footnote))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .lineSpacing(2.5)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Button {
                app.startTutor()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "camera.viewfinder")
                        .font(.system(size: 14, weight: .semibold))
                    Text("拍照搜题：拍一下，AI 分步解析")
                        .font(.app(.subheadline, weight: .semibold))
                    Spacer(minLength: 4)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundStyle(AppTheme.brand)
                .padding(.horizontal, 12)
                .frame(minHeight: 46)
                .background(AppTheme.brandSoft.opacity(0.7), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle(scale: 0.98))
            .accessibilityIdentifier("practice.scan")
        }
        .padding(.vertical, 14)
        .padding(.trailing, 14)
        .padding(.leading, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(AppTheme.stroke, lineWidth: 1)
        )
    }
}
