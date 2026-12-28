import SwiftUI
import ZuoTiJiaCore

// MARK: - Question

struct SolveQuestionCard: View {
    let question: Question
    let isVariant: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                SubjectBadge(subject: question.subject)
                Text(question.difficultyLabel)
                    .font(.app(.caption2, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                if isVariant {
                    Text("同类题")
                        .font(.app(.caption2, weight: .semibold))
                        .foregroundStyle(AppTheme.sky)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(AppTheme.skySoft, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
                Spacer(minLength: 4)
                if let point = question.knowledgePoints.first {
                    Text(point)
                        .font(.app(.caption))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .lineLimit(1)
                }
            }
            Text(question.stem)
                .font(.display(.title3, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
        .notebookCard(padding: 18, radius: 16, margin: question.subject.tint)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("solve.questionCard")
    }
}

// MARK: - Choices

struct ChoiceOptionRow: View {
    let option: QuestionOption
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(option.id)
                    .font(.display(.subheadline, weight: .bold))
                    .foregroundStyle(isSelected ? AppTheme.onBrand : AppTheme.ink)
                    .frame(width: 32, height: 32)
                    .background(isSelected ? AppTheme.brandFill : AppTheme.canvas, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(isSelected ? Color.clear : AppTheme.strokeStrong, lineWidth: 1)
                    )
                Text(option.text)
                    .font(.app(.body, weight: isSelected ? .semibold : .regular))
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(AppTheme.brand)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
            .background(isSelected ? AppTheme.brandSoft : AppTheme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isSelected ? AppTheme.brand : AppTheme.stroke, lineWidth: isSelected ? 1.6 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.985))
        .accessibilityLabel("选项\(option.id)，\(option.text)")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("solve.option.\(option.id)")
    }
}

// MARK: - Hints

struct HintBubble: View {
    let index: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("提示 \(index + 1)")
                .font(.app(.caption, weight: .bold))
                .foregroundStyle(AppTheme.highlighterInk)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(AppTheme.highlighter, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
            Text(text)
                .font(.app(.subheadline))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(2.5)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(AppTheme.highlighterSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(AppTheme.highlighter.opacity(0.55), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("solve.hint.\(index)")
    }
}

// MARK: - Attribution

struct AttributionTypeCard: View {
    let errorType: ErrorType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: errorType.symbolName)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(errorType.tint)
                        .frame(width: 28, height: 28)
                        .background(errorType.softTint, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    Spacer(minLength: 4)
                    Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(isSelected ? AppTheme.brand : AppTheme.strokeStrong)
                }
                Text(errorType.displayName)
                    .font(.app(.subheadline, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text(errorType.summary)
                    .font(.app(.caption))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 116, alignment: .topLeading)
            .background(isSelected ? AppTheme.brandSoft : AppTheme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isSelected ? AppTheme.brand : AppTheme.stroke, lineWidth: isSelected ? 1.6 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.975))
        .accessibilityLabel("\(errorType.displayName)，\(errorType.summary)")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("attribution.type.\(errorType.rawValue)")
    }
}

// MARK: - Steps

struct StepTimelineView: View {
    let steps: [SolutionStep]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(index + 1)")
                        .font(.display(.footnote, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.brand)
                        .frame(width: 26, height: 26)
                        .background(AppTheme.brandSoft, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(step.title)
                            .font(.app(.subheadline, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                        Text(step.detail)
                            .font(.app(.subheadline))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .lineSpacing(2.5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 13)
                if index < steps.count - 1 {
                    Hairline().padding(.leading, 38)
                }
            }
        }
        .surfaceCard(padding: 16, radius: 16, shadow: false)
    }
}

// MARK: - Answer review

struct AnswerReviewCard: View {
    let question: Question
    let userAnswer: String
    let referenceAnswer: String
    let isCorrect: Bool
    let wasSkipped: Bool
    let selectedErrorType: ErrorType?

    private var referenceDisplay: String {
        guard question.answerKind == .singleChoice, let option = question.options.first(where: { $0.id == referenceAnswer }) else {
            return referenceAnswer
        }
        return "\(option.id). \(option.text)"
    }

    private var badgeText: String {
        if isCorrect { return "答对了" }
        return wasSkipped ? "已看解析" : "需订正"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                SubjectBadge(subject: question.subject)
                Spacer(minLength: 4)
                if !referenceAnswer.isEmpty {
                    CorrectionStamp(
                        text: badgeText,
                        tint: isCorrect ? AppTheme.success : AppTheme.coral,
                        background: isCorrect ? AppTheme.successSoft : AppTheme.coralSoft
                    )
                }
            }

            Text(question.stem)
                .font(.display(.body, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 3) {
                Text("你的答案")
                    .font(.app(.caption, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
                Text(wasSkipped ? "未作答，直接看了思路" : userAnswer)
                    .font(.app(.body, weight: .semibold))
                    .foregroundStyle(isCorrect ? AppTheme.ink : AppTheme.coralInk)
                    .strikethrough(!isCorrect && !wasSkipped, color: AppTheme.coral.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, 12)
            .overlay(alignment: .leading) {
                Rectangle().fill(isCorrect ? AppTheme.success : AppTheme.coral).frame(width: 2)
            }

            if !referenceAnswer.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Text("参考答案")
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.inkSecondary)
                    Text(referenceDisplay)
                        .font(.display(.title3, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.highlighterSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(AppTheme.highlighter.opacity(0.6), lineWidth: 1)
                )
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("solve.referenceAnswer")
            }

            if let selectedErrorType {
                HStack(spacing: 8) {
                    Text("本次错因")
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.inkSecondary)
                    ErrorTypeBadge(errorType: selectedErrorType)
                }
            }
        }
        .notebookCard(padding: 16, radius: 16, margin: question.subject.tint)
    }
}

// MARK: - Solution summary (photo search / AI solve)

/// 拍照搜题直接展示的题目与参考答案：不显示“你的答案”，把重点放在思路和结论上。
struct SolutionSummaryCard: View {
    let question: Question

    private var referenceDisplay: String {
        guard question.answerKind == .singleChoice,
              let option = question.options.first(where: { $0.id == question.answer }) else {
            return question.answer
        }
        return "\(option.id). \(option.text)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                SubjectBadge(subject: question.subject)
                Text(question.difficultyLabel)
                    .font(.app(.caption2, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                Spacer(minLength: 4)
                Text(question.isAIGenerated ? "AI 解析" : "题目解析")
                    .font(.app(.caption2, weight: .semibold))
                    .foregroundStyle(AppTheme.brand)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(AppTheme.brand.opacity(0.35), lineWidth: 1)
                    )
            }

            Text(question.stem)
                .font(.display(.body, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)

            if !question.options.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(question.options) { option in
                        HStack(alignment: .top, spacing: 8) {
                            Text("\(option.id).")
                                .font(.app(.subheadline, weight: option.id == question.answer ? .bold : .medium))
                                .foregroundStyle(option.id == question.answer ? AppTheme.success : AppTheme.inkSecondary)
                                .frame(width: 22, alignment: .leading)
                            Text(option.text)
                                .font(.app(.subheadline, weight: option.id == question.answer ? .semibold : .regular))
                                .foregroundStyle(AppTheme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.canvas, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            if !question.answer.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Text("参考答案")
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.inkSecondary)
                    Text(referenceDisplay)
                        .font(.display(.title2, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.highlighterSoft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(AppTheme.highlighter.opacity(0.6), lineWidth: 1)
                )
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("solve.referenceAnswer")
            }
        }
        .notebookCard(padding: 16, radius: 16, margin: question.subject.tint)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("solve.solutionSummary")
    }
}

// MARK: - Mastery

struct MasteryProgressRow: View {
    let status: MasteryStatus
    let streak: Int

    var body: some View {
        HStack(spacing: 8) {
            Text("掌握进度")
                .font(.app(.caption, weight: .semibold))
                .foregroundStyle(AppTheme.inkSecondary)
            ProgressDots(filled: min(max(streak, 0), 3), tint: status == .mastered ? AppTheme.success : AppTheme.brand)
            Spacer(minLength: 4)
            Text(status == .mastered ? "已掌握" : "连续答对 \(min(max(streak, 0), 3)) / 3 次")
                .font(.app(.caption, weight: .semibold))
                .foregroundStyle(AppTheme.inkSecondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(AppTheme.stroke, lineWidth: 1)
        )
    }
}
