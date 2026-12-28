import Foundation
import Observation
import ZuoTiJiaCore

@MainActor
@Observable
final class SolveModel {
    enum Phase: Hashable {
        case answering
        case attributing
        case selfAssess
        case explanation
    }

    enum InputMode {
        case singleChoice
        case text
        case freeResponse
    }

    private let library: SeedLibrary
    let rootQuestionID: String

    private(set) var launch: SolveLaunch
    private(set) var question: Question
    private(set) var hintLadder: HintLadder

    var phase: Phase = .answering
    var response: String = ""
    var selectedOptionID: String?
    var revealedHints: Int = 0
    var selectedErrorType: ErrorType?
    var errorNote: String = ""

    private(set) var gradeResult: GradeResult?
    private(set) var suggestion: AttributionSuggestion?
    private(set) var aiEvaluation: AIEvaluation?
    private(set) var evaluationNote: String?
    private(set) var outcome: SolveOutcome?
    private(set) var statusMessage: String?
    private(set) var isSubmitting: Bool = false
    private(set) var isPreparingVariant: Bool = false
    private(set) var variantError: String?
    private(set) var wasSkipped: Bool = false
    private(set) var wasTrackedAtStart: Bool = false
    private(set) var usedHintsAtSubmit: Int = 0

    private var startedAt: Date
    private var didRecordCurrentAttempt = false
    private var triedVariantIDs: Set<String>

    init(launch: SolveLaunch, library: SeedLibrary, now: Date = .now) {
        self.library = library
        self.launch = launch
        self.question = launch.question
        self.rootQuestionID = launch.question.rootID
        self.hintLadder = HintLadder(hints: launch.question.hints)
        self.wasTrackedAtStart = launch.isReview
        self.startedAt = now
        self.triedVariantIDs = [launch.question.id]
        if launch.isSolutionOnly {
            self.phase = .explanation
            self.statusMessage = launch.agentNote ?? "AI 老师已完成分步解析。"
        }
    }

    // MARK: - Derived state

    var inputMode: InputMode {
        if question.answerKind == .singleChoice && !question.options.isEmpty {
            return .singleChoice
        }
        if question.answerKind == .freeResponse || question.answer.isEmpty {
            return .freeResponse
        }
        return .text
    }

    var effectiveResponse: String {
        if inputMode == .singleChoice {
            return selectedOptionID ?? ""
        }
        return response
    }

    var trimmedResponse: String {
        effectiveResponse.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSubmit: Bool {
        !trimmedResponse.isEmpty && !isSubmitting
    }

    var visibleHints: [String] {
        hintLadder.visibleHints(revealed: revealedHints)
    }

    var hasMoreHints: Bool {
        revealedHints < hintLadder.total
    }

    var isCorrectOutcome: Bool {
        outcome?.isCorrect == true
    }

    var isIncorrectOutcome: Bool {
        guard let outcome else { return false }
        return !outcome.isCorrect
    }

    var suggestionLabel: String? {
        guard let suggestion else { return nil }
        switch suggestion.source {
        case .ai: return "AI 老师猜测"
        case .rule: return gradeResult?.matchedMistake != nil ? "根据你的作答判断" : "建议"
        case .student: return "你的判断"
        }
    }

    var selfAssessChecklist: [String] {
        question.rubric.isEmpty
            ? ["我的答案回应了题目的每一个问题", "关键步骤写得清楚，单位和结论完整", "我能用自己的话复述思路，并检查结果"]
            : question.rubric
    }

    var explanationTextForSpeech: String {
        var parts: [String] = []
        if !question.answer.isEmpty {
            parts.append("参考答案是：\(question.answer)。")
        }
        for (index, step) in question.steps.enumerated() {
            parts.append("第\(index + 1)步，\(step.title)。\(step.detail)")
        }
        return parts.joined(separator: " ")
    }

    // MARK: - Answering

    func selectOption(_ id: String) {
        guard phase == .answering else { return }
        selectedOptionID = id
    }

    @discardableResult
    func revealNextHint() -> Bool {
        guard phase == .answering, hasMoreHints else { return false }
        revealedHints += 1
        return true
    }

    func submit(app: AppModel, now: Date = .now) async {
        guard phase == .answering, !isSubmitting else { return }
        let answerText = trimmedResponse
        guard !answerText.isEmpty else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        usedHintsAtSubmit = revealedHints
        wasSkipped = false

        let local = DeterministicGrader.grade(question: question, response: answerText)
        gradeResult = local

        switch local.correctness {
        case .correct:
            completeCorrect(app: app, selfReported: false, note: nil, now: now)

        case .incorrect:
            var evaluation: AIEvaluation?
            if question.isAIGenerated, let provider = app.makeAIProvider() {
                do {
                    let result = try await provider.evaluate(
                        TutorEvaluateInput(question: question, studentAnswer: answerText, grade: app.store.profileSnapshot.grade)
                    )
                    evaluation = result
                    aiEvaluation = result
                } catch {
                    // 归因失败不阻塞学习：下方会回退到本地规则建议。
                    evaluation = nil
                }
            }
            beginAttribution(app: app, grade: local, ai: evaluation, skipped: false)

        case .needsReview:
            if question.isAIGenerated, question.answerKind == .freeResponse, !question.answer.isEmpty, let provider = app.makeAIProvider() {
                do {
                    let evaluation = try await provider.evaluate(
                        TutorEvaluateInput(question: question, studentAnswer: answerText, grade: app.store.profileSnapshot.grade)
                    )
                    aiEvaluation = evaluation
                    switch evaluation.correctness {
                    case .correct:
                        completeCorrect(app: app, selfReported: false, note: evaluation.feedback.isEmpty ? nil : evaluation.feedback, now: now)
                    case .incorrect:
                        let incorrectGrade = GradeResult(correctness: .incorrect, matchedMistake: nil, normalizedResponse: local.normalizedResponse)
                        gradeResult = incorrectGrade
                        beginAttribution(app: app, grade: incorrectGrade, ai: evaluation, skipped: false)
                    case .needsReview:
                        evaluationNote = evaluation.feedback.isEmpty
                            ? "AI 老师觉得还需要你自己核对一下。先对照思路自查，再选择结果。"
                            : evaluation.feedback
                        phase = .selfAssess
                    }
                } catch {
                    evaluationNote = "AI 老师暂时没回应（\(friendlyMessage(error))）。先对照思路自查一下，稍后可以再试。"
                    phase = .selfAssess
                }
            } else {
                if question.isAIGenerated && question.answerKind == .freeResponse && question.answer.isEmpty {
                    evaluationNote = "当前没有可用的 AI 老师，先对照思路自查。"
                }
                phase = .selfAssess
            }
        }
    }

    /// 不提交答案，直接看解析：仍然先经过错因确认并收进错题本，避免“抄答案式学习”。
    func skipAndExplain() {
        guard phase == .answering else { return }
        usedHintsAtSubmit = revealedHints
        wasSkipped = true
        let skippedGrade = GradeResult(correctness: .incorrect, matchedMistake: nil, normalizedResponse: "")
        gradeResult = skippedGrade
        aiEvaluation = nil
        let attribution = ErrorAttributor.suggest(question: question, grade: skippedGrade, skipped: true)
        suggestion = attribution
        selectedErrorType = attribution?.errorType ?? .method
        errorNote = ""
        phase = .attributing
    }

    // MARK: - Attribution & self assessment

    private func beginAttribution(app: AppModel, grade: GradeResult, ai: AIEvaluation?, skipped: Bool) {
        wasSkipped = skipped
        aiEvaluation = ai
        let attribution = ErrorAttributor.suggest(question: question, grade: grade, skipped: skipped, ai: ai)
        suggestion = attribution
        selectedErrorType = attribution?.errorType ?? question.likelyErrorTypes.first ?? .method
        errorNote = ""
        phase = .attributing
    }

    func confirmAttribution(app: AppModel, now: Date = .now) {
        guard phase == .attributing, !didRecordCurrentAttempt else { return }
        let errorType = selectedErrorType ?? suggestion?.errorType ?? .method
        let tracked = app.store.progress(for: question.id) != nil || wasTrackedAtStart
        let answer = effectiveResponse.trimmingCharacters(in: .whitespacesAndNewlines)

        _ = app.store.recordAttempt(
            question: question,
            isCorrect: false,
            skipped: wasSkipped,
            usedHints: usedHintsAtSubmit,
            errorType: errorType,
            durationSeconds: elapsedSeconds(now: now),
            source: launch.source,
            isReview: tracked,
            now: now
        )
        let progress = app.store.recordMistake(
            question: question,
            errorType: errorType,
            note: errorNote,
            now: now
        )
        didRecordCurrentAttempt = true
        outcome = SolveOutcome(questionID: question.id, isCorrect: false, skipped: wasSkipped, wasTracked: tracked)
        let due = AppFormat.dueLabel(progress?.nextReviewAt, now: now)
        if wasSkipped {
            statusMessage = "没关系，先看懂也是进步。已收进错题本，\(due)再练一次。"
        } else if answer.isEmpty {
            statusMessage = "已收进错题本，\(due)再练一次。"
        } else {
            statusMessage = "已收进错题本，\(due)会提醒你重做。"
        }
        phase = .explanation
    }

    func confirmSelfAssess(understood: Bool, app: AppModel, now: Date = .now) {
        guard phase == .selfAssess, !didRecordCurrentAttempt else { return }
        usedHintsAtSubmit = revealedHints
        if understood {
            completeCorrect(app: app, selfReported: true, note: nil, now: now)
        } else {
            let incorrectGrade = GradeResult(correctness: .incorrect, matchedMistake: nil, normalizedResponse: DeterministicGrader.normalize(effectiveResponse))
            gradeResult = incorrectGrade
            let ai = aiEvaluation?.correctness == .incorrect ? aiEvaluation : nil
            aiEvaluation = ai
            wasSkipped = false
            // 学生主动说“还不太会”时，默认建议“方法不会”，而不是让规则回退到“概念不清”。
            let attribution = ErrorAttributor.suggest(question: question, grade: incorrectGrade, skipped: true, ai: ai)
            suggestion = attribution
            selectedErrorType = attribution?.errorType ?? .method
            errorNote = ""
            phase = .attributing
        }
    }

    private func completeCorrect(app: AppModel, selfReported: Bool, note: String?, now: Date) {
        guard !didRecordCurrentAttempt else { return }
        let tracked = app.store.progress(for: question.id) != nil || wasTrackedAtStart
        _ = app.store.recordAttempt(
            question: question,
            isCorrect: true,
            skipped: false,
            usedHints: usedHintsAtSubmit,
            errorType: nil,
            durationSeconds: elapsedSeconds(now: now),
            source: launch.source,
            isReview: tracked,
            now: now
        )
        didRecordCurrentAttempt = true
        gradeResult = GradeResult(correctness: .correct, normalizedResponse: DeterministicGrader.normalize(effectiveResponse))
        outcome = SolveOutcome(questionID: question.id, isCorrect: true, skipped: false, wasTracked: tracked)

        if tracked, let progress = app.store.applyCorrectIfTracked(questionID: question.id, now: now) {
            let updated = app.store.progress(for: question.id)
            let streak = updated?.correctStreak ?? 1
            let due = AppFormat.dueLabel(updated?.nextReviewAt, now: now)
            switch progress {
            case .mastered:
                statusMessage = "连续答对 3 次，这道题已经标记为「已掌握」。下次巩固：\(due)。"
            case .reviewing:
                statusMessage = "已推进复习计划：连续答对 \(streak) / 3 次，下次复习：\(due)。"
            case .learning:
                statusMessage = "复习计划已更新。"
            }
        } else if let note, !note.isEmpty {
            statusMessage = note
        } else if selfReported {
            statusMessage = "已按你的自查记为答对。能讲清楚思路，比只写对答案更重要。"
        } else {
            statusMessage = "答对了，保持这个思路。"
        }
        phase = .explanation
    }

    // MARK: - Variants

    private func nextSeedVariant() -> Question? {
        library.questions.first { candidate in
            candidate.parentID == rootQuestionID && !triedVariantIDs.contains(candidate.id)
        }
    }

    func loadVariant(app: AppModel, now: Date = .now) async {
        guard launch.allowsVariant, !isPreparingVariant else { return }
        variantError = nil
        if let variant = nextSeedVariant() {
            switchTo(variant, source: .variant, app: app, now: now)
            return
        }
        guard let provider = app.makeAIProvider() else {
            variantError = "内置同类题已经练完了。连接 AI 老师后，可以继续生成新的同类题。"
            return
        }
        let base = library.question(id: rootQuestionID) ?? question
        let reference = base.answer.isEmpty ? question.answer : base.answer
        guard !reference.isEmpty else {
            variantError = "这道题没有标准答案，暂时不能自动生成同类题。"
            return
        }
        isPreparingVariant = true
        defer { isPreparingVariant = false }
        do {
            let variants = try await provider.generateVariants(
                VariantInput(question: base, referenceAnswer: reference, count: 2, grade: app.store.profileSnapshot.grade)
            )
            if let variant = variants.first(where: { !triedVariantIDs.contains($0.id) }) {
                switchTo(variant, source: .variant, app: app, now: now)
            } else {
                variantError = "AI 老师这次没有生成可用的新题，请再试一次。"
            }
        } catch {
            variantError = friendlyMessage(error)
        }
    }

    private func switchTo(_ variant: Question, source: AttemptSource, app: AppModel, now: Date) {
        let tracked = app.store.progress(for: variant.id) != nil
        triedVariantIDs.insert(variant.id)
        question = variant
        launch = SolveLaunch(
            question: variant,
            source: source,
            isReview: tracked,
            modeTitle: launch.modeTitle,
            allowsVariant: launch.allowsVariant,
            finishTitle: launch.finishTitle
        )
        hintLadder = HintLadder(hints: variant.hints)
        phase = .answering
        response = ""
        selectedOptionID = nil
        revealedHints = 0
        usedHintsAtSubmit = 0
        gradeResult = nil
        suggestion = nil
        aiEvaluation = nil
        evaluationNote = nil
        outcome = nil
        statusMessage = nil
        selectedErrorType = nil
        errorNote = ""
        variantError = nil
        wasSkipped = false
        didRecordCurrentAttempt = false
        wasTrackedAtStart = tracked
        startedAt = now
    }

    // MARK: - Helpers

    func elapsedSeconds(now: Date = .now) -> Double {
        max(1, now.timeIntervalSince(startedAt))
    }
}
