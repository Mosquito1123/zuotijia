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
            AppBackground()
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
                icon: "person.2",
                title: "还没有可汇总的记录",
                message: "等孩子完成几次答疑或练习后，这里会自动生成一页家长简报。",
                actionTitle: "去练习",
                action: {
                    app.router.selectedTab = .practice
                    dismiss()
                },
                testID: "parent.emptyPractice"
            )
            .surfaceCard(padding: 6, radius: 16, shadow: false)
            privacyNotice
        }
        .padding(.horizontal, AppTheme.horizontalPadding)
        .padding(.top, 6)
        .padding(.bottom, 32)
    }

    private func content(_ report: WeeklyReport, _ profile: ProfileSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 16) {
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
            VStack(alignment: .leading, spacing: 8) {
                Eyebrow(text: "\(profile.gradeName) · \(AppFormat.dateRange(start, end))", tint: AppTheme.sky)
                Text("给家长的一周学习简报")
                    .font(.display(.title, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text("只呈现学习行为和下一步建议，不给孩子贴标签。")
                    .font(.app(.footnote))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                parentStat(icon: "clock", tint: AppTheme.brand, title: "学习时长", value: "\(report.totalMinutes)", unit: "分钟", testID: "parent.stat.minutes")
                parentStat(icon: "checkmark", tint: AppTheme.brand, title: "完成题目", value: "\(report.totalAttempts)", unit: "题", testID: "parent.stat.attempts")
                parentStat(icon: "target", tint: AppTheme.sky, title: "整体正确率", value: "\(report.accuracyPercent)", unit: "%", testID: "parent.stat.accuracy")
                parentStat(icon: "checkmark.seal", tint: AppTheme.success, title: "已掌握错题", value: "\(report.masteredCount)", unit: "道", testID: "parent.stat.mastered")
            }
        }
        .surfaceCard(padding: 20, radius: 18, fill: AppTheme.card, shadow: false)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(AppTheme.sky)
                .frame(height: 4)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 18, topTrailingRadius: 18))
        }
    }

    private func parentStat(icon: String, tint: Color, title: String, value: String, unit: String, testID: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.app(.caption, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.display(.title2, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(unit)
                    .font(.app(.caption, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(value)\(unit)")
        .accessibilityIdentifier(testID)
    }

    private func strengthsCard(_ report: WeeklyReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("值得肯定")
                .font(.display(.headline, weight: .bold))
                .foregroundStyle(AppTheme.ink)
            if report.strengths.isEmpty {
                Text("本周记录还不多，但只要开始练习，就值得肯定。")
                    .font(.app(.subheadline))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(report.strengths, id: \.self) { item in
                    bulletRow(icon: "checkmark", tint: AppTheme.success, text: item)
                }
            }
        }
        .surfaceCard(padding: 16, radius: 16, shadow: false)
    }

    private func suggestionsCard(_ report: WeeklyReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("可以这样支持孩子")
                .font(.display(.headline, weight: .bold))
                .foregroundStyle(AppTheme.ink)
            ForEach(Array(report.suggestions.enumerated()), id: \.offset) { index, item in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.display(.caption, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.brand)
                        .frame(width: 22, height: 22)
                        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    Text(item)
                        .font(.app(.subheadline))
                        .foregroundStyle(AppTheme.ink)
                        .lineSpacing(2.5)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
            }
        }
        .surfaceCard(padding: 16, radius: 16, fill: AppTheme.brandSoft.opacity(0.7), shadow: false)
    }

    @ViewBuilder
    private func focusCard(_ report: WeeklyReport) -> some View {
        if !report.weakKnowledgePoints.isEmpty || !report.errorDistribution.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("现阶段可以关注")
                    .font(.display(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                if !report.weakKnowledgePoints.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Eyebrow(text: "薄弱知识点")
                        FlowLayout(spacing: 8, lineSpacing: 8) {
                            ForEach(report.weakKnowledgePoints.prefix(5)) { point in
                                Pill(text: "\(point.name) · \(point.count) 次", icon: "target", foreground: AppTheme.ink, background: AppTheme.canvas)
                            }
                        }
                    }
                }
                if !report.errorDistribution.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Eyebrow(text: "错因分布")
                        ForEach(report.errorDistribution) { item in
                            HStack(spacing: 8) {
                                RoundedRectangle(cornerRadius: 1)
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
            .surfaceCard(padding: 16, radius: 16, shadow: false)
        }
    }

    private func summaryCard(_ report: WeeklyReport) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("本周小结")
                .font(.display(.headline, weight: .bold))
                .foregroundStyle(AppTheme.ink)
            Text(report.insight)
                .font(.display(.body, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .surfaceCard(padding: 16, radius: 16, shadow: false)
    }

    private var privacyNotice: some View {
        InlineNotice(
            text: "这份周报在本机生成，只有你主动分享时内容才会离开设备。AI 老师不会自动把学习记录或成绩发给任何人。",
            icon: "lock",
            tone: .info
        )
    }

    private func bulletRow(icon: String, tint: Color, text: String) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(tint)
                .frame(width: 20, height: 20)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                .padding(.top, 1)
            Text(text)
                .font(.app(.subheadline))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(2.5)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: - Share

    private func shareControl(_ report: WeeklyReport, _ profile: ProfileSnapshot) -> some View {
        ShareLink(item: shareText(report, profile)) {
            Image(systemName: "square.and.arrow.up")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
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
