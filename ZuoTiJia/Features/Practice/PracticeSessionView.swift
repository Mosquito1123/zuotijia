import SwiftUI
import UIKit
import ZuoTiJiaCore

struct PracticeSessionView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let launch: PracticeLaunch

    @State private var index = 0
    @State private var results: [SolveOutcome] = []
    @State private var isFinished = false
    @State private var showExitConfirm = false
    @State private var startedAt = Date()
    @State private var finishedAt: Date?

    private var currentItem: PracticeItem? {
        guard launch.items.indices.contains(index) else { return nil }
        return launch.items[index]
    }

    private var correctCount: Int {
        results.filter(\.isCorrect).count
    }

    private var incorrectResults: [SolveOutcome] {
        results.filter { !$0.isCorrect }
    }

    private var skippedCount: Int {
        results.filter(\.skipped).count
    }

    var body: some View {
        ZStack {
            if isFinished {
                summaryView
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            } else if let item = currentItem {
                SolveScreen(
                    launch: SolveLaunch(
                        question: item.question,
                        source: item.source,
                        isReview: item.isReview,
                        modeTitle: launch.title,
                        allowsVariant: false,
                        finishTitle: index == launch.items.count - 1 ? "完成练习" : "下一题"
                    ),
                    headerProgress: "\(index + 1) / \(launch.items.count)",
                    onClose: {
                        if index == 0 && results.isEmpty {
                            dismiss()
                        } else {
                            showExitConfirm = true
                        }
                    },
                    onFinish: { outcome in
                        handleFinish(outcome)
                    }
                )
                .id(index)
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: isFinished)
        .confirmationDialog("先练到这里？", isPresented: $showExitConfirm, titleVisibility: .visible) {
            Button("继续练习", role: .cancel) {}
            Button("退出练习", role: .destructive) { dismiss() }
        } message: {
            Text("已完成的 \(results.count) 道题已经保存，下次可以接着练。")
        }
        .onAppear {
            if results.isEmpty && index == 0 {
                startedAt = Date()
            }
        }
    }

    private func handleFinish(_ outcome: SolveOutcome) {
        results.append(outcome)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if index + 1 < launch.items.count {
            withAnimation(.easeInOut(duration: 0.22)) {
                index += 1
            }
        } else {
            finishedAt = Date()
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.snappy(duration: 0.35)) {
                isFinished = true
            }
        }
    }

    // MARK: - Summary

    private var elapsedSeconds: Double {
        max(1, (finishedAt ?? Date()).timeIntervalSince(startedAt))
    }

    private var accuracy: Double {
        results.isEmpty ? 0 : Double(correctCount) / Double(results.count)
    }

    private var summaryTitle: String {
        if results.isEmpty { return "这一组练完了" }
        if correctCount == results.count { return "全部答对" }
        if correctCount == 0 { return "错题已经收好了" }
        return "这一组练完了"
    }

    private var summaryMessage: String {
        if results.isEmpty {
            return "没有产生作答记录，可以再试一组。"
        }
        if correctCount == results.count {
            return "这一组全部答对。保持手感，下一次可以挑战更有难度的题。"
        }
        if correctCount == 0 {
            return "做错的 \(incorrectResults.count) 道题已经自动收进错题本，明天会安排复习。先弄懂一道，就是进步。"
        }
        var text = "做错的 \(incorrectResults.count) 道题已经收进错题本，并按间隔安排复习。"
        if skippedCount > 0 {
            text += "其中 \(skippedCount) 道是直接看了思路，也会按计划重做。"
        }
        return text
    }

    private var summaryView: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Spacer()
                        IconButton(icon: "xmark", accessibilityLabel: "关闭", tint: AppTheme.ink, size: 44) {
                            dismiss()
                        }
                        .accessibilityIdentifier("practice.summary.close")
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            CorrectionStamp(
                                text: correctCount == results.count && !results.isEmpty ? "全对" : "完成",
                                tint: correctCount == results.count && !results.isEmpty ? AppTheme.success : AppTheme.brand,
                                background: correctCount == results.count && !results.isEmpty ? AppTheme.successSoft : AppTheme.brandSoft
                            )
                            Text("\(launch.title) · 完成 \(results.count) 题")
                                .font(.app(.footnote, weight: .medium))
                                .foregroundStyle(AppTheme.inkSecondary)
                        }
                        Text(summaryTitle)
                            .font(.display(.largeTitle, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("practice.summaryTitle")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, AppTheme.horizontalPadding)
                    .padding(.top, 2)

                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 16) {
                            ProgressRing(
                                progress: accuracy,
                                size: 92,
                                lineWidth: 8,
                                tint: AppTheme.brandFill,
                                trackColor: AppTheme.divider
                            ) {
                                VStack(spacing: 0) {
                                    Text("\(Int((accuracy * 100).rounded()))%")
                                        .font(.display(.title2, weight: .bold))
                                        .monospacedDigit()
                                        .foregroundStyle(AppTheme.ink)
                                    Text("正确率")
                                        .font(.app(.caption2, weight: .medium))
                                        .foregroundStyle(AppTheme.inkSecondary)
                                }
                            }
                            .accessibilityLabel("正确率 \(Int((accuracy * 100).rounded()))%")

                            VStack(spacing: 12) {
                                summaryStat(icon: "checkmark", tint: AppTheme.success, title: "答对", value: "\(correctCount) 题")
                                summaryStat(icon: "arrow.triangle.2.circlepath", tint: AppTheme.coral, title: "需巩固", value: "\(incorrectResults.count) 题")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        Hairline()
                        HStack(spacing: 8) {
                            Text("本次用时")
                                .font(.app(.footnote))
                                .foregroundStyle(AppTheme.inkSecondary)
                            Spacer()
                            Text(AppFormat.duration(elapsedSeconds))
                                .font(.display(.subheadline, weight: .bold))
                                .foregroundStyle(AppTheme.ink)
                        }
                    }
                    .surfaceCard(padding: 18, radius: 16, shadow: false)
                    .padding(.horizontal, AppTheme.horizontalPadding)

                    InlineNotice(
                        text: summaryMessage,
                        icon: incorrectResults.isEmpty ? "checkmark.seal" : "book.closed",
                        tone: incorrectResults.isEmpty ? .positive : .info
                    )
                    .accessibilityIdentifier("practice.summaryMessage")
                    .padding(.horizontal, AppTheme.horizontalPadding)

                    if !incorrectResults.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("本次需要巩固")
                                .font(.display(.headline, weight: .bold))
                                .foregroundStyle(AppTheme.ink)
                            ForEach(Array(incorrectResults.enumerated()), id: \.element.questionID) { index, outcome in
                                if let item = launch.items.first(where: { $0.question.id == outcome.questionID }) {
                                    HStack(alignment: .top, spacing: 10) {
                                        Text("\(index + 1)")
                                            .font(.display(.caption, weight: .bold))
                                            .monospacedDigit()
                                            .foregroundStyle(AppTheme.sunInk)
                                            .frame(width: 22, height: 22)
                                            .background(AppTheme.sunSoft, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                                        Text(item.question.stem)
                                            .font(.app(.footnote, weight: .medium))
                                            .foregroundStyle(AppTheme.ink)
                                            .lineLimit(2)
                                            .multilineTextAlignment(.leading)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Spacer(minLength: 4)
                                    }
                                    if index < incorrectResults.count - 1 {
                                        Hairline().padding(.leading, 32)
                                    }
                                }
                            }
                        }
                        .surfaceCard(padding: 16, radius: 16, shadow: false)
                        .padding(.horizontal, AppTheme.horizontalPadding)
                    }

                    VStack(spacing: 10) {
                        PrimaryButton("完成", icon: "checkmark", testID: "practice.finish") {
                            dismiss()
                        }

                        if !incorrectResults.isEmpty {
                            PrimaryButton("去错题本看看", icon: "book.closed", kind: .soft, testID: "practice.goMistakes") {
                                app.router.selectedTab = .mistakes
                                dismiss()
                            }
                        }
                    }
                    .padding(.horizontal, AppTheme.horizontalPadding)
                }
                .padding(.bottom, 34)
            }
            .scrollIndicators(.hidden)
        }
        .accessibilityIdentifier("practice.summary")
    }

    private func summaryStat(icon: String, tint: Color, title: String, value: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(tint)
                .frame(width: 22, height: 22)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            Text(title)
                .font(.app(.footnote))
                .foregroundStyle(AppTheme.inkSecondary)
            Spacer(minLength: 4)
            Text(value)
                .font(.app(.subheadline, weight: .bold))
                .foregroundStyle(AppTheme.ink)
        }
    }
}
