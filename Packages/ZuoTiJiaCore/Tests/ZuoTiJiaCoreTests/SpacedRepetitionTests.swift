import XCTest
@testable import ZuoTiJiaCore

final class SpacedRepetitionTests: XCTestCase {
    private let calendar = TestSupport.calendar

    func testInitialMistakeIsDueNextCalendarDay() {
        let now = TestSupport.date(2026, 12, 26, 22, 30)
        let state = SpacedRepetitionScheduler.initialMistake(now: now, calendar: calendar)
        XCTAssertEqual(state.status, .learning)
        XCTAssertEqual(state.intervalIndex, 0)
        XCTAssertEqual(state.correctStreak, 0)
        XCTAssertEqual(state.nextReviewAt, TestSupport.date(2026, 12, 27, 0, 0))
        XCTAssertFalse(SpacedRepetitionScheduler.isDue(nextReviewAt: state.nextReviewAt, now: now, calendar: calendar))
        XCTAssertFalse(SpacedRepetitionScheduler.isDue(nextReviewAt: state.nextReviewAt, now: TestSupport.date(2026, 12, 26, 23, 59), calendar: calendar))
        XCTAssertTrue(SpacedRepetitionScheduler.isDue(nextReviewAt: state.nextReviewAt, now: TestSupport.date(2026, 12, 27, 0, 1), calendar: calendar))
        XCTAssertTrue(SpacedRepetitionScheduler.isDue(nextReviewAt: state.nextReviewAt, now: TestSupport.date(2026, 12, 29, 8, 0), calendar: calendar))
        XCTAssertFalse(SpacedRepetitionScheduler.isDue(nextReviewAt: nil, now: now, calendar: calendar))
    }

    func testThreeConsecutiveCorrectReviewsMasterTheItem() {
        var state = SpacedRepetitionScheduler.initialMistake(now: TestSupport.date(2026, 12, 26, 10), calendar: calendar)

        state = SpacedRepetitionScheduler.applyReview(state: state, isCorrect: true, now: TestSupport.date(2026, 12, 27, 9), calendar: calendar)
        XCTAssertEqual(state.status, .reviewing)
        XCTAssertEqual(state.correctStreak, 1)
        XCTAssertEqual(state.intervalIndex, 1)
        XCTAssertEqual(state.nextReviewAt, TestSupport.date(2026, 12, 30, 0), "Dec 27 + 3 days")

        state = SpacedRepetitionScheduler.applyReview(state: state, isCorrect: true, now: TestSupport.date(2026, 12, 30, 20), calendar: calendar)
        XCTAssertEqual(state.status, .reviewing)
        XCTAssertEqual(state.correctStreak, 2)
        XCTAssertEqual(state.intervalIndex, 2)
        XCTAssertEqual(state.nextReviewAt, TestSupport.date(2027, 1, 6, 0), "Dec 30 + 7 days")

        state = SpacedRepetitionScheduler.applyReview(state: state, isCorrect: true, now: TestSupport.date(2027, 1, 6, 8), calendar: calendar)
        XCTAssertEqual(state.status, .mastered)
        XCTAssertEqual(state.correctStreak, 3)
        XCTAssertEqual(state.intervalIndex, 3)
        XCTAssertEqual(state.nextReviewAt, TestSupport.date(2027, 1, 20, 0), "Jan 6 + 14 days")

        state = SpacedRepetitionScheduler.applyReview(state: state, isCorrect: true, now: TestSupport.date(2027, 1, 20, 8), calendar: calendar)
        XCTAssertEqual(state.status, .mastered)
        XCTAssertEqual(state.correctStreak, 4)
        XCTAssertEqual(state.intervalIndex, 4)
        XCTAssertEqual(state.nextReviewAt, TestSupport.date(2027, 2, 19, 0), "Jan 20 + 30 days")

        // 间隔封顶在 30 天，连续答对次数继续累计。
        state = SpacedRepetitionScheduler.applyReview(state: state, isCorrect: true, now: TestSupport.date(2027, 2, 19, 8), calendar: calendar)
        XCTAssertEqual(state.intervalIndex, 4)
        XCTAssertEqual(state.correctStreak, 5)
        XCTAssertEqual(state.nextReviewAt, TestSupport.date(2027, 3, 21, 0))
    }

    func testWrongReviewResetsSchedule() {
        let initial = SpacedRepetitionScheduler.initialMistake(now: TestSupport.date(2026, 12, 26, 10), calendar: calendar)
        let mastered = ReviewState(
            intervalIndex: 3,
            correctStreak: 3,
            nextReviewAt: TestSupport.date(2027, 1, 20, 0),
            status: .mastered
        )
        let reset = SpacedRepetitionScheduler.applyReview(state: mastered, isCorrect: false, now: TestSupport.date(2027, 1, 20, 9), calendar: calendar)
        XCTAssertEqual(reset.status, .learning)
        XCTAssertEqual(reset.correctStreak, 0)
        XCTAssertEqual(reset.intervalIndex, 0)
        XCTAssertEqual(reset.nextReviewAt, TestSupport.date(2027, 1, 21, 0))
        XCTAssertNotEqual(initial, reset)

        let fromNil = SpacedRepetitionScheduler.applyReview(state: nil, isCorrect: false, now: TestSupport.date(2026, 12, 26, 10), calendar: calendar)
        XCTAssertEqual(fromNil, initial)
    }

    func testStateRoundTripsFromSummary() {
        let next = TestSupport.date(2026, 12, 30)
        let summary = TestSupport.makeProgress(
            id: "q",
            status: .reviewing,
            addedAt: TestSupport.date(2026, 12, 20),
            nextReviewAt: next,
            intervalIndex: 1,
            correctStreak: 1
        )
        let state = SpacedRepetitionScheduler.state(for: summary)
        XCTAssertEqual(state?.nextReviewAt, next)
        XCTAssertEqual(state?.intervalIndex, 1)
        XCTAssertEqual(state?.correctStreak, 1)
        XCTAssertEqual(state?.status, .reviewing)

        let noDate = ProgressSummary(
            id: "q2", subject: .math, status: .learning, errorType: nil, knowledgePoints: [],
            addedAt: next, updatedAt: next, nextReviewAt: nil, intervalIndex: 0, correctStreak: 0, wrongCount: 1
        )
        XCTAssertNil(SpacedRepetitionScheduler.state(for: noDate))
    }
}
