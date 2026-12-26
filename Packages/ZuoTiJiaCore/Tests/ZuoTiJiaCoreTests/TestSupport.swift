import XCTest
@testable import ZuoTiJiaCore

enum TestSupport {
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.locale = Locale(identifier: "zh_CN")
        return calendar
    }

    static func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 10, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    static func makeProgress(
        id: String,
        subject: Subject = .math,
        status: MasteryStatus = .learning,
        errorType: ErrorType? = .calculation,
        knowledgePoints: [String] = [],
        addedAt: Date = TestSupport.date(2026, 12, 20),
        nextReviewAt: Date? = nil,
        intervalIndex: Int = 0,
        correctStreak: Int = 0,
        wrongCount: Int = 1
    ) -> ProgressSummary {
        ProgressSummary(
            id: id,
            subject: subject,
            status: status,
            errorType: errorType,
            knowledgePoints: knowledgePoints,
            addedAt: addedAt,
            updatedAt: addedAt,
            nextReviewAt: nextReviewAt ?? addedAt,
            intervalIndex: intervalIndex,
            correctStreak: correctStreak,
            wrongCount: wrongCount
        )
    }

    static func makeAttempt(
        questionID: String = "q",
        subject: Subject = .math,
        correct: Bool = true,
        duration: Double = 120,
        timestamp: Date,
        source: AttemptSource = .tutor,
        errorType: ErrorType? = nil
    ) -> Attempt {
        Attempt(
            questionID: questionID,
            subject: subject,
            isCorrect: correct,
            errorType: correct ? nil : errorType,
            durationSeconds: duration,
            timestamp: timestamp,
            source: source
        )
    }
}
