import Foundation
import ZuoTiJiaCore

struct SolveLaunch: Hashable {
    var question: Question
    var source: AttemptSource
    var isReview: Bool
    var modeTitle: String
    var allowsVariant: Bool
    var finishTitle: String
    /// 拍照搜题 / AI 搜题：跳过作答，直接进入分步解析与追问。
    var startInExplanation: Bool
    /// Agent 复核摘要，展示在解析页顶部。
    var agentNote: String?

    init(
        question: Question,
        source: AttemptSource,
        isReview: Bool = false,
        modeTitle: String,
        allowsVariant: Bool = true,
        finishTitle: String = "完成",
        startInExplanation: Bool = false,
        agentNote: String? = nil
    ) {
        self.question = question
        self.source = source
        self.isReview = isReview
        self.modeTitle = modeTitle
        self.allowsVariant = allowsVariant
        self.finishTitle = finishTitle
        self.startInExplanation = startInExplanation
        self.agentNote = agentNote
    }

    var isSolutionOnly: Bool {
        startInExplanation && !question.answer.isEmpty && !question.isLocalGuide
    }
}

struct SolveOutcome: Hashable {
    let questionID: String
    let isCorrect: Bool
    let skipped: Bool
    let wasTracked: Bool
}

struct PracticeSessionSummary: Equatable {
    let total: Int
    let correct: Int
    let skipped: Int
    let elapsedSeconds: Double
}
