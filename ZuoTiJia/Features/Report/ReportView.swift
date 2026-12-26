import Charts
import SwiftUI
import UIKit
import ZuoTiJiaCore

struct ReportView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    @State private var shareURL: URL?
    @State private var shareImage: UIImage?

    private var now: Date { Date() }

    var body: some View {
        let report = app.store.weeklyReport(now: now)
        ZStack {
            AppBackground()
            VStack(spacing: 0) {
                TopBar(
                    title: "学习报告",
                    subtitle: "近 7 天 · \(AppFormat.dateRange(report.dailyActivity.first?.date ?? report.periodStart, report.dailyActivity.last?.date ?? now))",
                    leadingIcon: "chevron.left",
                    leadingLabel: "返回",
                    trailing: AnyView(shareControl(report)),
                    onLeading: { dismiss() }
                )
                ScrollView {
                    if report.totalAttempts == 0 {
                        emptyContent
                    } else {
                        reportContent(report)
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .task(id: shareSignature(report)) {
            prepareShare(report)
        }
    }

    // MARK: - Content

    private var emptyContent: some View {
        VStack(spacing: 16) {
            EmptyStateView(
                icon: "chart.bar.xaxis",
                title: "还没有学习记录",
                message: "完成一次答疑或练习后，这里会出现你的正确率、学习节奏、学科掌握和薄弱点。",
                actionTitle: "去问一道题",
                action: { app.startTutor() },
                testID: "report.emptyTutor"
            )
            .surfaceCard(padding: 6, radius: 28)

            NavigationLink {
                ParentReportView()
            } label: {
                parentReportRow
            }
            .buttonStyle(PressableStyle(scale: 0.985))
            .accessibilityIdentifier("report.parent")
        }
        .padding(.horizontal, AppTheme.horizontalPadding)
        .padding(.top, 6)
        .padding(.bottom, 32)
    }

    private func reportContent(_ report: WeeklyReport) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            summaryCard(report)
            rhythmCard(report)
            errorCard(report)
            subjectCard(report)
            insightCard(report)

            NavigationLink {
                ParentReportView()
            } label: {
                parentReportRow
            }
            .buttonStyle(PressableStyle(scale: 0.985))
            .accessibilityIdentifier("report.parent")

            Label("报告在本机根据学习记录生成 · 数据只存在你的设备上", systemImage: "lock.fill")
                .font(.app(.caption))
                .foregroundStyle(AppTheme.inkSecondary)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, AppTheme.horizontalPadding)
        .padding(.top, 6)
        .padding(.bottom, 34)
    }

    private func summaryCard(_ report: WeeklyReport) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Pill(text: "近 7 天学习概览", icon: "calendar", foreground: AppTheme.ink, background: AppTheme.canvas)
                    Text("本周正确率")
                        .font(.app(.subheadline, weight: .medium))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .padding(.top, 2)
                    Text("\(report.accuracyPercent)%")
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .foregroundStyle(AppTheme.ink)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .accessibilityIdentifier("report.accuracy")
                    Text(report.comparisonText)
                        .font(.app(.footnote))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                ProgressRing(
                    progress: report.accuracy,
                    size: 102,
                    lineWidth: 11,
                    tint: AppTheme.brand,
                    trackColor: AppTheme.stroke.opacity(0.55)
                ) {
                    VStack(spacing: 0) {
                        Text("\(report.totalMinutes)")
                            .font(.system(size: 25, weight: .heavy, design: .rounded))
                            .foregroundStyle(AppTheme.ink)
                        Text("分钟")
                            .font(.app(.caption2, weight: .medium))
                            .foregroundStyle(AppTheme.inkSecondary)
                    }
                }
                .accessibilityLabel("近 7 天学习 \(report.totalMinutes) 分钟，正确率 \(report.accuracyPercent)%")
            }

            Divider().overlay(AppTheme.divider)

            HStack(spacing: 0) {
                metric(value: "\(report.totalAttempts)", unit: "题", label: "完成练习", testID: "report.totalAttempts")
                metricDivider
                metric(value: "\(report.streakDays)", unit: "天", label: "连续学习", testID: "report.streak")
                metricDivider
                metric(value: "\(report.masteredCount)", unit: "道", label: "已掌握错题", testID: "report.mastered")
            }
        }
        .surfaceCard(padding: 20, radius: 28)
    }

    private func metric(value: String, unit: String, label: String, testID: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
                Text(unit)
                    .font(.app(.caption, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            Text(label)
                .font(.app(.caption))
                .foregroundStyle(AppTheme.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(testID)
    }

    private var metricDivider: some View {
        Rectangle()
            .fill(AppTheme.divider)
            .frame(width: 1, height: 34)
            .padding(.horizontal, 10)
    }

    private func rhythmCard(_ report: WeeklyReport) -> some View {
        let first = report.dailyActivity.first?.date ?? report.periodStart
        let last = report.dailyActivity.last?.date ?? now
        let domainStart = first.addingTimeInterval(-12 * 3600)
        let domainEnd = last.addingTimeInterval(12 * 3600)
        let todayStart = Calendar.current.startOfDay(for: now)
        let summary = report.dailyActivity.map { "\(AppFormat.weekdayShort($0.date)) \($0.minutes) 分钟" }.joined(separator: "，")
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("学习节奏")
                    .font(.app(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("每天的学习时长（分钟）")
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            Chart(report.dailyActivity) { day in
                BarMark(
                    x: .value("日期", day.date, unit: .day),
                    y: .value("分钟", day.minutes)
                )
                .foregroundStyle(Calendar.current.isDate(day.date, inSameDayAs: todayStart) ? AppTheme.brand : AppTheme.brand.opacity(0.38))
                .cornerRadius(6)
            }
            .chartXScale(domain: domainStart...domainEnd)
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                        .foregroundStyle(AppTheme.divider)
                    AxisValueLabel()
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(AppTheme.inkSecondary)
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated), centered: true)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(AppTheme.inkSecondary)
                }
            }
            .frame(height: 168)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("最近 7 天学习时长：\(summary)")
            .accessibilityIdentifier("report.rhythmChart")
        }
        .surfaceCard(padding: 18, radius: 24)
    }

    private func errorCard(_ report: WeeklyReport) -> some View {
        let total = report.errorDistribution.reduce(0) { $0 + $1.count }
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("错因分布")
                    .font(.app(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("当前还没掌握的错题，主要卡在哪里")
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            if report.errorDistribution.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(AppTheme.brand)
                    Text("当前没有待巩固的错题。新的错因会在你做错题目后自动统计。")
                        .font(.app(.footnote))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(AppTheme.brandSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                HStack(alignment: .center, spacing: 16) {
                    Chart(report.errorDistribution) { item in
                        SectorMark(
                            angle: .value("错题数", item.count),
                            innerRadius: .ratio(0.62),
                            angularInset: 2
                        )
                        .cornerRadius(4)
                        .foregroundStyle(item.errorType.tint)
                    }
                    .frame(width: 128, height: 128)
                    .chartLegend(.hidden)
                    .overlay {
                        VStack(spacing: 0) {
                            Text("\(total)")
                                .font(.system(size: 24, weight: .heavy, design: .rounded))
                                .foregroundStyle(AppTheme.ink)
                            Text("道错题")
                                .font(.app(.caption2, weight: .medium))
                                .foregroundStyle(AppTheme.inkSecondary)
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(report.errorDistribution.map { "\($0.errorType.displayName) \($0.count) 道" }.joined(separator: "，"))

                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(report.errorDistribution.prefix(5)) { item in
                            HStack(spacing: 7) {
                                Circle()
                                    .fill(item.errorType.tint)
                                    .frame(width: 8, height: 8)
                                Text(item.errorType.displayName)
                                    .font(.app(.footnote, weight: .medium))
                                    .foregroundStyle(AppTheme.ink)
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                Text("\(item.count) 道")
                                    .font(.app(.footnote, weight: .semibold))
                                    .foregroundStyle(AppTheme.inkSecondary)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .surfaceCard(padding: 18, radius: 24)
    }

    private func subjectCard(_ report: WeeklyReport) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text("学科掌握")
                    .font(.app(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("近 7 天各学科的正确率与学习时长")
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
            if report.subjectStats.isEmpty {
                Text("完成一次分学科练习后，这里会出现学科掌握情况。")
                    .font(.app(.footnote))
                    .foregroundStyle(AppTheme.inkSecondary)
            } else {
                let shown = Array(report.subjectStats.prefix(5))
                ForEach(Array(shown.enumerated()), id: \.element.id) { index, stat in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            SubjectBadge(subject: stat.subject)
                            Spacer(minLength: 4)
                            Text("做对 \(stat.correct) / \(stat.attempts) 题")
                                .font(.app(.caption))
                                .foregroundStyle(AppTheme.inkSecondary)
                            Text(AppFormat.percent(stat.accuracy))
                                .font(.app(.subheadline, weight: .bold))
                                .foregroundStyle(AppTheme.ink)
                        }
                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(AppTheme.canvas)
                                Capsule()
                                    .fill(stat.subject.tint)
                                    .frame(width: max(10, proxy.size.width * stat.accuracy))
                            }
                        }
                        .frame(height: 8)
                        .accessibilityHidden(true)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(stat.subject.displayName)，做对 \(stat.correct) 题，共 \(stat.attempts) 题，正确率 \(AppFormat.percent(stat.accuracy))，用时 \(stat.minutes) 分钟")
                    if index < shown.count - 1 {
                        Divider().overlay(AppTheme.divider)
                    }
                }
            }
        }
        .surfaceCard(padding: 18, radius: 24)
    }

    private func insightCard(_ report: WeeklyReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(AppTheme.brand)
                Text("本周小结")
                    .font(.app(.headline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
            }
            Text(report.insight)
                .font(.app(.body, weight: .medium))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("report.insight")
            if !report.weakKnowledgePoints.isEmpty {
                FlowLayout(spacing: 8, lineSpacing: 8) {
                    ForEach(report.weakKnowledgePoints.prefix(5)) { point in
                        Pill(text: "\(point.name) · \(point.count) 次", icon: "target", foreground: AppTheme.ink, background: AppTheme.card)
                    }
                }
            }
        }
        .surfaceCard(padding: 18, radius: 24, fill: AppTheme.brandSoft)
    }

    private var parentReportRow: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.skySoft)
                    .frame(width: 44, height: 44)
                Image(systemName: "person.2.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.sky)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("家长周报")
                    .font(.app(.subheadline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("一页看懂本周学习情况，方便分享给爸妈")
                    .font(.app(.footnote))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 6)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(AppTheme.inkTertiary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(AppTheme.stroke.opacity(0.9), lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    // MARK: - Sharing

    private func shareSignature(_ report: WeeklyReport) -> String {
        "\(report.totalAttempts)-\(report.correctAttempts)-\(report.totalMinutes)-\(report.streakDays)-\(report.masteredCount)-\(report.insight)"
    }

    private var shareText: String {
        let report = app.store.weeklyReport(now: now)
        return """
        做题家 · 近 7 天学习报告
        正确率 \(report.accuracyPercent)% · 学习 \(report.totalMinutes) 分钟 · 完成 \(report.totalAttempts) 题
        连续学习 \(report.streakDays) 天 · 已掌握错题 \(report.masteredCount) 道
        本周小结：\(report.insight)
        """
    }

    @ViewBuilder
    private func shareControl(_ report: WeeklyReport) -> some View {
        if let shareURL {
            ShareLink(
                item: shareURL,
                preview: SharePreview(
                    "做题家 · 学习周报",
                    image: shareImage.map { Image(uiImage: $0) } ?? Image(systemName: "chart.bar.xaxis")
                )
            ) {
                shareIcon
            }
            .accessibilityLabel("分享学习周报")
            .accessibilityIdentifier("report.share")
        } else {
            ShareLink(item: shareText) {
                shareIcon
            }
            .accessibilityLabel("分享学习周报")
            .accessibilityIdentifier("report.share")
        }
    }

    private var shareIcon: some View {
        Image(systemName: "square.and.arrow.up")
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(AppTheme.ink)
            .frame(width: 44, height: 44)
            .background(AppTheme.card, in: Circle())
            .overlay(Circle().strokeBorder(AppTheme.stroke, lineWidth: 1))
            .contentShape(Circle())
    }

    @MainActor
    private func prepareShare(_ report: WeeklyReport) {
        let renderer = ImageRenderer(content: ReportShareCard(report: report))
        renderer.scale = 3
        renderer.isOpaque = true
        guard let image = renderer.uiImage, let data = image.pngData() else {
            shareURL = nil
            shareImage = nil
            return
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("zuotijia-weekly-report.png")
        do {
            try data.write(to: url, options: .atomic)
            shareImage = image
            shareURL = url
        } catch {
            shareURL = nil
            shareImage = nil
        }
    }
}

// MARK: - Share card

struct ReportShareCard: View {
    let report: WeeklyReport

    private var range: String {
        AppFormat.dateRange(report.dailyActivity.first?.date ?? report.periodStart, report.dailyActivity.last?.date ?? report.periodEnd)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            AppTheme.heroGradient
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(red: 1.0, green: 0.78, blue: 0.43).opacity(0.45), .clear],
                        center: .center,
                        startRadius: 2,
                        endRadius: 150
                    )
                )
                .frame(width: 320, height: 320)
                .offset(x: 250, y: -110)
            Circle()
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
                .frame(width: 280, height: 280)
                .offset(x: 230, y: -60)
            Circle()
                .stroke(Color.white.opacity(0.07), lineWidth: 1)
                .frame(width: 390, height: 390)
                .offset(x: 230, y: -60)

            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 8) {
                    BrandMark(size: 30)
                    Text("做题家 · 学习周报")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Spacer(minLength: 8)
                    Text(range)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.88))
                }

                Text("这一周，\n又弄懂了一些。")
                    .font(.system(size: 29, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .lineSpacing(2)

                HStack(alignment: .lastTextBaseline, spacing: 8) {
                    Text("\(report.accuracyPercent)%")
                        .font(.system(size: 48, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("本周正确率")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.9))
                        Text("学习 \(report.totalMinutes) 分钟")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.88))
                    }
                    .padding(.bottom, 8)
                }

                Rectangle()
                    .fill(Color.white.opacity(0.18))
                    .frame(height: 1)

                HStack(spacing: 0) {
                    shareStat(value: "\(report.totalAttempts)", label: "完成题目")
                    shareDivider
                    shareStat(value: "\(report.streakDays)", label: "连续学习天数")
                    shareDivider
                    shareStat(value: "\(report.masteredCount)", label: "已掌握错题")
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("本周小结")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 1.0, green: 0.84, blue: 0.58))
                    Text(report.insight)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(.white)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.14), lineWidth: 1))

                HStack(spacing: 6) {
                    Text("把不会的，练成会的。")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.92))
                    Spacer(minLength: 4)
                    Image(systemName: "lock.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white.opacity(0.82))
                    Text("本地生成")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.86))
                }
            }
            .padding(24)
        }
        .frame(width: 360)
        .clipped()
    }

    private func shareStat(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
            Text(label)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.88))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var shareDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.18))
            .frame(width: 1, height: 32)
            .padding(.horizontal, 8)
    }
}
