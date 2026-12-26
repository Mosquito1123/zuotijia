import SwiftUI
import ZuoTiJiaCore

struct ParentReportView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    private var now: Date { Date() }

    var body: some View {
        let report = app.store.weeklyReport(now: now)
        let profile = app.store.profileSnapshot
        ZStack {
            AppBackground(accent: AppTheme.sky)
            VStack(spacing: 0) {
                TopBar(
                    title: "家长周报",
                    subtitle: "\(profile.gradeName) · 近 7 天",
                    leadingIcon: "chevron.left",
                    leadingLabel: "返回",
                    trailing: AnyView(shareControl(report, profile)),
                    onLeading: { dismiss() }
                )
                ScrollView {
                    if report.totalAttempts == 0 {
                        emptyContent
                    } else {
                        content(report, profile)
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }

    private var emptyContent: some View {
        VStack(spacing: 14) {
            EmptyStateView(
                icon: "person.2.fill",
                title: "还没有可汇总的记录",
                message: "等孩子完成几次答疑或练习后，这里会自动生成一页家长简报。",
                actionTitle: "去练习",
                action: {
                    app.router.selectedTab = .practice
                    dismiss()
                },
                testID: "parent.emptyPractice"
            )
            .surfaceCard(padding: 6, radius: 28)
            privacyNotice
        }
        .padding(.horizontal, AppTheme.horizontalPadding)
        .padding(.top, 6)
        .padding(.bottom, 32)
    }

    private func content(_ report: WeeklyReport, _ profile: ProfileSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            heroCard(report, profile)
            strengthsCard(report)
            suggestionsCard(report)
            focusCard(report)
            summaryCard(report)
            privacyNotice
            Text("做题家 · 陪孩子把不会的，练成会的。")
                .font(.app(.caption, weight: .medium))
                .foregroundStyle(AppTheme.inkSecondary)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, AppTheme.horizontalPadding)
        .padding(.top, 6)
        .padding(.bottom, 34)
    }

    private func heroCard(_ report: WeeklyReport, _ profile: ProfileSnapshot) -> some View {
        let start = report.dailyActivity.first?.date ?? report.periodStart
        let end = report.dailyActivity.last?.date ?? now
        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Pill(text: "\(profile.gradeName) · \(AppFormat.dateRange(start, end))", icon: "calendar", foreground: AppTheme.ink, background: Color.white.opacity(0.75))
                Text("给家长的一周学习简报")
                    .font(.app(.title2, weight: .heavy))
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text("只呈现学习行为和下一步建议，不给孩子贴标签。")
                    .font(.app(.footnote))
                    .foregroundStyle(AppTheme.inkSecondary)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                parentStat(icon: "clock.fill", tint: AppTheme.brand, title: "学习时长", value: AppFormat.minutes(report.totalMinutes), testID: "parent.stat.minutes")
                parentStat(icon: "checkmark.circle.fill", tint: AppTheme.brand, title: "完成题目", value: "\(report.totalAttempts) 题", testID: "parent.stat.attempts")
                parentStat(icon: "target", tint: AppTheme.sky, title: "整体正确率", value: "\(report.accuracyPercent)%", testID: "parent.stat.accuracy")
                parentStat(icon: "checkmark.seal.fill", tint: AppTheme.brand, title: "已掌握错题", value: "\(report.masteredCount) 道", testID: "parent.stat.mastered")
            }
        }
        .surfaceCard(padding: 20, radius: 28, fill: AppTheme.skySoft)
    }

    private func parentStat(icon: String, tint: Color, title: String, value: String, testID: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.app(.caption, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            Text(value)
                .font(.system(size: 21, weight: .heavy, design: .rounded))
                .foregroundStyle(AppTheme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(testID)
    }

    private func strengthsCard(_ report: WeeklyReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "hand.thumbsup.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(AppTheme.brand)
                Text("值得肯定")
                    .font(.app(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
            }
            if report.strengths.isEmpty {
                Text("本周记录还不多，但只要开始练习，就值得肯定。")
                    .font(.app(.subheadline))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(report.strengths, id: \.self) { item in
                    bulletRow(icon: "checkmark.circle.fill", tint: AppTheme.brand, text: item)
                }
            }
        }
        .surfaceCard(padding: 18, radius: 24)
    }

    private func suggestionsCard(_ report: WeeklyReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(AppTheme.coral)
                Text("可以这样支持孩子")
                    .font(.app(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
            }
            ForEach(Array(report.suggestions.enumerated()), id: \.offset) { index, item in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.app(.caption, weight: .heavy))
                        .foregroundStyle(AppTheme.brand)
                        .frame(width: 24, height: 24)
                        .background(AppTheme.card, in: Circle())
                    Text(item)
                        .font(.app(.subheadline))
                        .foregroundStyle(AppTheme.ink)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
            }
        }
        .surfaceCard(padding: 18, radius: 24, fill: AppTheme.brandSoft)
    }

    @ViewBuilder
    private func focusCard(_ report: WeeklyReport) -> some View {
        if !report.weakKnowledgePoints.isEmpty || !report.errorDistribution.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "scope")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(AppTheme.sunInk)
                    Text("现阶段可以关注")
                        .font(.app(.headline, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                }
                if !report.weakKnowledgePoints.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("薄弱知识点")
                            .font(.app(.caption, weight: .semibold))
                            .foregroundStyle(AppTheme.inkSecondary)
                        FlowLayout(spacing: 8, lineSpacing: 8) {
                            ForEach(report.weakKnowledgePoints.prefix(5)) { point in
                                Pill(text: "\(point.name) · \(point.count) 次", icon: "target", foreground: AppTheme.ink, background: AppTheme.canvas)
                            }
                        }
                    }
                }
                if !report.errorDistribution.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("错因分布")
                            .font(.app(.caption, weight: .semibold))
                            .foregroundStyle(AppTheme.inkSecondary)
                        ForEach(report.errorDistribution) { item in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(item.errorType.tint)
                                    .frame(width: 8, height: 8)
                                Text(item.errorType.displayName)
                                    .font(.app(.subheadline, weight: .medium))
                                    .foregroundStyle(AppTheme.ink)
                                Text(item.errorType.summary)
                                    .font(.app(.caption))
                                    .foregroundStyle(AppTheme.inkSecondary)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                Text("\(item.count) 道")
                                    .font(.app(.footnote, weight: .semibold))
                                    .foregroundStyle(AppTheme.inkSecondary)
                            }
                        }
                    }
                }
                Text("建议先关注“卡在哪里”，再一起想办法；不用一次解决所有问题。")
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .surfaceCard(padding: 18, radius: 24)
        }
    }

    private func summaryCard(_ report: WeeklyReport) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("本周小结")
                .font(.app(.headline, weight: .bold))
                .foregroundStyle(AppTheme.ink)
            Text(report.insight)
                .font(.app(.body, weight: .medium))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .surfaceCard(padding: 18, radius: 24)
    }

    private var privacyNotice: some View {
        InlineNotice(
            text: "这份周报在本机生成，只有你主动分享时内容才会离开设备。AI 老师不会自动把学习记录或成绩发给任何人。",
            icon: "lock.fill",
            tone: .info
        )
    }

    private func bulletRow(icon: String, tint: Color, text: String) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint)
                .padding(.top, 2)
            Text(text)
                .font(.app(.subheadline))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: - Share

    private func shareControl(_ report: WeeklyReport, _ profile: ProfileSnapshot) -> some View {
        ShareLink(item: shareText(report, profile)) {
            Image(systemName: "square.and.arrow.up")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(AppTheme.ink)
                .frame(width: 44, height: 44)
                .background(AppTheme.card, in: Circle())
                .overlay(Circle().strokeBorder(AppTheme.stroke, lineWidth: 1))
                .contentShape(Circle())
        }
        .accessibilityLabel("分享家长周报")
        .accessibilityIdentifier("parent.share")
    }

    private func shareText(_ report: WeeklyReport, _ profile: ProfileSnapshot) -> String {
        let start = report.dailyActivity.first?.date ?? report.periodStart
        let end = report.dailyActivity.last?.date ?? now
        let strengths = report.strengths.isEmpty ? "本周已开始留下学习记录。" : report.strengths.joined(separator: " ")
        let suggestions = report.suggestions.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
        return """
        做题家 · 家长周报（\(profile.gradeName) · \(AppFormat.dateRange(start, end))）
        学习 \(report.totalMinutes) 分钟 · 完成 \(report.totalAttempts) 题 · 正确率 \(report.accuracyPercent)% · 已掌握错题 \(report.masteredCount) 道

        值得肯定：\(strengths)

        可以这样支持孩子：
        \(suggestions)

        本周小结：\(report.insight)
        """
    }
}
