import Foundation
import ZuoTiJiaCore

struct SolveLaunch: Hashable {
    var question: Question
    var source: AttemptSource
    var isReview: Bool
    var modeTitle: String
    var allowsVariant: Bool
    var finishTitle: String

    init(
        question: Question,
        source: AttemptSource,
        isReview: Bool = false,
        modeTitle: String,
        allowsVariant: Bool = true,
        finishTitle: String = "完成"
    ) {
        self.question = question
        self.source = source
        self.isReview = isReview
        self.modeTitle = modeTitle
        self.allowsVariant = allowsVariant
        self.finishTitle = finishTitle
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
