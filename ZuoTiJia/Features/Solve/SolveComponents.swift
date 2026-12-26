import SwiftUI
import ZuoTiJiaCore

struct SolveQuestionCard: View {
    let question: Question
    let isVariant: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                SubjectBadge(subject: question.subject)
                Pill(
                    text: question.difficultyLabel,
                    foreground: AppTheme.inkSecondary,
                    background: AppTheme.canvas,
                    fontSize: .caption2
                )
                if isVariant {
                    Pill(
                        text: "同类题",
                        icon: "arrow.triangle.branch",
                        foreground: AppTheme.ink,
                        background: AppTheme.skySoft,
                        fontSize: .caption2
                    )
                }
                Spacer(minLength: 4)
                if let point = question.knowledgePoints.first {
                    Text(point)
                        .font(.app(.caption, weight: .medium))
                        .foregroundStyle(AppTheme.inkSecondary)
                        .lineLimit(1)
                }
            }
            Text(question.stem)
                .font(.app(.title3, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
        }
        .surfaceCard(padding: 20, radius: 28)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("solve.questionCard")
    }
}

struct ChoiceOptionRow: View {
    let option: QuestionOption
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(option.id)
                    .font(.app(.subheadline, weight: .heavy))
                    .foregroundStyle(isSelected ? AppTheme.onBrand : AppTheme.inkSecondary)
                    .frame(width: 32, height: 32)
                    .background(isSelected ? AppTheme.brandFill : AppTheme.canvas, in: Circle())
                    .overlay(Circle().strokeBorder(isSelected ? Color.clear : AppTheme.stroke, lineWidth: 1))
                Text(option.text)
                    .font(.app(.body, weight: .medium))
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(AppTheme.brand)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(isSelected ? AppTheme.brandSoft : AppTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(isSelected ? AppTheme.brand : AppTheme.stroke, lineWidth: isSelected ? 1.6 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .accessibilityLabel("选项\(option.id)，\(option.text)")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("solve.option.\(option.id)")
    }
}

struct HintBubble: View {
    let index: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                Circle()
                    .fill(AppTheme.sunSoft)
                    .frame(width: 30, height: 30)
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(AppTheme.sunInk)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("提示 \(index + 1)")
                    .font(.app(.caption, weight: .semibold))
                    .foregroundStyle(AppTheme.inkSecondary)
                Text(text)
                    .font(.app(.subheadline))
                    .foregroundStyle(AppTheme.ink)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(AppTheme.sunSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("solve.hint.\(index)")
    }
}

struct AttributionTypeCard: View {
    let errorType: ErrorType
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(errorType.softTint)
                            .frame(width: 32, height: 32)
                        Image(systemName: errorType.symbolName)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(errorType.tint)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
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
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
            .background(isSelected ? AppTheme.brandSoft : AppTheme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(isSelected ? AppTheme.brand : AppTheme.stroke, lineWidth: isSelected ? 1.6 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressableStyle(scale: 0.97))
        .accessibilityLabel("\(errorType.displayName)，\(errorType.summary)")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("attribution.type.\(errorType.rawValue)")
    }
}

struct StepTimelineView: View {
    let steps: [SolutionStep]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(index + 1)")
                        .font(.app(.footnote, weight: .heavy))
                        .foregroundStyle(AppTheme.brand)
                        .frame(width: 28, height: 28)
                        .background(AppTheme.brandSoft, in: Circle())
                    VStack(alignment: .leading, spacing: 4) {
                        Text(step.title)
                            .font(.app(.subheadline, weight: .bold))
                            .foregroundStyle(AppTheme.ink)
                        Text(step.detail)
                            .font(.app(.subheadline))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 13)
                if index < steps.count - 1 {
                    Divider()
                        .overlay(AppTheme.divider)
                        .padding(.leading, 40)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 6)
        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(AppTheme.stroke.opacity(0.85), lineWidth: 1))
    }
}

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

    private var badgeIcon: String {
        if isCorrect { return "checkmark" }
        return wasSkipped ? "book.fill" : "pencil"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                SubjectBadge(subject: question.subject)
                Spacer(minLength: 4)
                if !referenceAnswer.isEmpty {
                    Pill(
                        text: badgeText,
                        icon: badgeIcon,
                        foreground: isCorrect ? AppTheme.brand : AppTheme.sunInk,
                        background: isCorrect ? AppTheme.brandSoft : AppTheme.sunSoft
                    )
                }
            }

            Text(question.stem)
                .font(.app(.subheadline, weight: .semibold))
                .foregroundStyle(AppTheme.ink)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .top, spacing: 10) {
                Image(systemName: isCorrect ? "checkmark.circle.fill" : "pencil.circle.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(isCorrect ? AppTheme.brand : AppTheme.sun)
                    .padding(.top, 1)
                VStack(alignment: .leading, spacing: 3) {
                    Text("你的答案")
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.inkSecondary)
                    Text(wasSkipped ? "未作答，直接看了思路" : userAnswer)
                        .font(.app(.body, weight: .semibold))
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !referenceAnswer.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("参考答案")
                        .font(.app(.caption, weight: .semibold))
                        .foregroundStyle(AppTheme.inkSecondary)
                    Text(referenceDisplay)
                        .font(.app(.title3, weight: .heavy))
                        .foregroundStyle(AppTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(isCorrect ? AppTheme.brandSoft : AppTheme.sunSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
        .surfaceCard(padding: 18, radius: 24)
    }
}

struct MasteryProgressRow: View {
    let status: MasteryStatus
    let streak: Int

    var body: some View {
        HStack(spacing: 8) {
            Text("掌握进度")
                .font(.app(.caption, weight: .semibold))
                .foregroundStyle(AppTheme.inkSecondary)
            ProgressDots(filled: min(max(streak, 0), 3), tint: status == .mastered ? AppTheme.brand : AppTheme.sky)
            Spacer(minLength: 4)
            Text(status == .mastered ? "已掌握" : "连续答对 \(min(max(streak, 0), 3)) / 3 次")
                .font(.app(.caption, weight: .semibold))
                .foregroundStyle(AppTheme.inkSecondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(AppTheme.card, in: Capsule())
        .overlay(Capsule().strokeBorder(AppTheme.stroke.opacity(0.9), lineWidth: 1))
    }
}
