import Foundation

public struct ReviewState: Equatable, Sendable {
    public var intervalIndex: Int
    public var correctStreak: Int
    public var nextReviewAt: Date
    public var status: MasteryStatus

    public init(intervalIndex: Int, correctStreak: Int, nextReviewAt: Date, status: MasteryStatus) {
        self.intervalIndex = intervalIndex
        self.correctStreak = correctStreak
        self.nextReviewAt = nextReviewAt
        self.status = status
    }
}

/// 间隔复习：首次做错 → 1 天后复习；之后每答对一次，间隔变为 3 / 7 / 14 / 30 天。
/// 连续答对 3 次即视为“已掌握”，但仍保留间隔更长的巩固复习。
public enum SpacedRepetitionScheduler {
    public static let intervals: [Int] = [1, 3, 7, 14, 30]
    public static let requiredCorrectStreakForMastery = 3

    public static func initialMistake(now: Date, calendar: Calendar = .current) -> ReviewState {
        ReviewState(
            intervalIndex: 0,
            correctStreak: 0,
            nextReviewAt: day(now, adding: intervals[0], calendar: calendar),
            status: .learning
        )
    }

    public static func applyReview(
        state: ReviewState?,
        isCorrect: Bool,
        now: Date,
        calendar: Calendar = .current
    ) -> ReviewState {
        guard let state else {
            return initialMistake(now: now, calendar: calendar)
        }
        if !isCorrect {
            return ReviewState(
                intervalIndex: 0,
                correctStreak: 0,
                nextReviewAt: day(now, adding: intervals[0], calendar: calendar),
                status: .learning
            )
        }
        let streak = state.correctStreak + 1
        let index = min(state.intervalIndex + 1, intervals.count - 1)
        return ReviewState(
            intervalIndex: index,
            correctStreak: streak,
            nextReviewAt: day(now, adding: intervals[index], calendar: calendar),
            status: streak >= requiredCorrectStreakForMastery ? .mastered : .reviewing
        )
    }

    public static func isDue(nextReviewAt: Date?, now: Date, calendar: Calendar = .current) -> Bool {
        guard let nextReviewAt else { return false }
        return calendar.startOfDay(for: nextReviewAt) <= calendar.startOfDay(for: now)
    }

    public static func state(for summary: ProgressSummary) -> ReviewState? {
        guard let nextReviewAt = summary.nextReviewAt else { return nil }
        return ReviewState(
            intervalIndex: summary.intervalIndex,
            correctStreak: summary.correctStreak,
            nextReviewAt: nextReviewAt,
            status: summary.status
        )
    }

    private static func day(_ date: Date, adding days: Int, calendar: Calendar) -> Date {
        let start = calendar.startOfDay(for: date)
        return calendar.date(byAdding: .day, value: days, to: start) ?? start
    }
}
