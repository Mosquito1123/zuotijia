import XCTest
@testable import ZuoTiJiaCore

final class ReportCalculatorTests: XCTestCase {
    private let calendar = TestSupport.calendar

    func testWeeklyReportAggregatesAttemptsProgressAndInsights() {
        let now = TestSupport.date(2026, 12, 26, 15, 0)
        let attempts: [Attempt] = [
            TestSupport.makeAttempt(questionID: "m1", subject: .math, correct: true, duration: 300, timestamp: TestSupport.date(2026, 12, 20, 10)),
            TestSupport.makeAttempt(questionID: "m2", subject: .math, correct: false, duration: 180, timestamp: TestSupport.date(2026, 12, 21, 11), errorType: .calculation),
            TestSupport.makeAttempt(questionID: "e1", subject: .english, correct: true, duration: 240, timestamp: TestSupport.date(2026, 12, 23, 9)),
            TestSupport.makeAttempt(questionID: "m3", subject: .math, correct: true, duration: 120, timestamp: TestSupport.date(2026, 12, 24, 9)),
            TestSupport.makeAttempt(questionID: "e2", subject: .english, correct: false, duration: 90, timestamp: TestSupport.date(2026, 12, 25, 9), errorType: .memory),
            TestSupport.makeAttempt(questionID: "m4", subject: .math, correct: true, duration: 300, timestamp: TestSupport.date(2026, 12, 26, 8)),
            TestSupport.makeAttempt(questionID: "c1", subject: .chinese, correct: true, duration: 600, timestamp: TestSupport.date(2026, 12, 26, 9))
        ]
        let progress: [ProgressSummary] = [
            TestSupport.makeProgress(id: "m2", subject: .math, status: .learning, errorType: .calculation, knowledgePoints: ["分数加法"], addedAt: TestSupport.date(2026, 12, 21)),
            TestSupport.makeProgress(id: "m3", subject: .math, status: .reviewing, errorType: .concept, knowledgePoints: ["分数加法", "通分"], addedAt: TestSupport.date(2026, 12, 20)),
            TestSupport.makeProgress(id: "e2", subject: .english, status: .mastered, errorType: .memory, knowledgePoints: ["时态"], addedAt: TestSupport.date(2026, 12, 1))
        ]

        let report = ReportCalculator.generate(attempts: attempts, progress: progress, dailyGoalMinutes: 15, now: now, calendar: calendar)

        XCTAssertEqual(report.dailyActivity.count, 7)
        XCTAssertEqual(report.dailyActivity.first?.date, TestSupport.date(2026, 12, 20, 0))
        XCTAssertEqual(report.dailyActivity.last?.date, TestSupport.date(2026, 12, 26, 0))
        XCTAssertEqual(report.dailyActivity.map(\.attempts), [1, 1, 0, 1, 1, 1, 2])
        XCTAssertEqual(report.dailyActivity.map(\.minutes), [5, 3, 0, 4, 2, 2, 15])
        XCTAssertEqual(report.totalMinutes, 31)
        XCTAssertEqual(report.totalAttempts, 7)
        XCTAssertEqual(report.correctAttempts, 5)
        XCTAssertEqual(report.accuracy, 5.0 / 7.0, accuracy: 1e-9)
        XCTAssertEqual(report.accuracyPercent, 71)
        XCTAssertEqual(report.activeDays, 6)
        XCTAssertEqual(report.streakDays, 4)
        XCTAssertEqual(report.dailyGoalMinutes, 15)
        XCTAssertEqual(report.todayMinutes, 15)
        XCTAssertEqual(report.todayAttempts, 2)

        XCTAssertEqual(report.learningCount, 1)
        XCTAssertEqual(report.reviewingCount, 1)
        XCTAssertEqual(report.masteredCount, 1)
        XCTAssertEqual(report.totalTracked, 3)
        XCTAssertEqual(report.masteryRate, 1.0 / 3.0, accuracy: 1e-9)

        XCTAssertEqual(report.subjectStats.map(\.subject), [.math, .english, .chinese])
        XCTAssertEqual(report.subjectStats[0].attempts, 4)
        XCTAssertEqual(report.subjectStats[0].correct, 3)
        XCTAssertEqual(report.subjectStats[0].minutes, 15)
        XCTAssertEqual(report.subjectStats[0].accuracy, 0.75, accuracy: 1e-9)
        XCTAssertEqual(report.subjectStats[1].attempts, 2)
        XCTAssertEqual(report.subjectStats[1].minutes, 6)
        XCTAssertEqual(report.subjectStats[2].minutes, 10)

        XCTAssertEqual(report.errorDistribution.map(\.errorType), [.concept, .calculation])
        XCTAssertEqual(report.errorDistribution.map(\.count), [1, 1])
        XCTAssertEqual(report.weakKnowledgePoints.first?.name, "分数加法")
        XCTAssertEqual(report.weakKnowledgePoints.first?.count, 2)
        XCTAssertFalse(report.weakKnowledgePoints.contains { $0.name == "时态" }, "已掌握知识点不计入薄弱点")

        XCTAssertTrue(report.insight.contains("分数加法"))
        XCTAssertTrue(report.insight.contains("2 次"))
        XCTAssertTrue(report.comparisonText.contains("第一个完整学习周"))
        XCTAssertFalse(report.strengths.isEmpty)
        XCTAssertTrue(report.strengths.contains { $0.contains("1 道错题") })
        XCTAssertFalse(report.suggestions.isEmpty)
        XCTAssertTrue(report.suggestions.contains { $0.contains("分数加法") })
        XCTAssertLessThanOrEqual(report.suggestions.count, 3)
    }

    func testEmptyDataProducesSafeZerosAndEncouragement() {
        let now = TestSupport.date(2026, 12, 26, 15, 0)
        let report = ReportCalculator.generate(attempts: [], progress: [], dailyGoalMinutes: 1, now: now, calendar: calendar)
        XCTAssertEqual(report.totalMinutes, 0)
        XCTAssertEqual(report.totalAttempts, 0)
        XCTAssertEqual(report.correctAttempts, 0)
        XCTAssertEqual(report.accuracy, 0)
        XCTAssertEqual(report.accuracyPercent, 0)
        XCTAssertEqual(report.activeDays, 0)
        XCTAssertEqual(report.streakDays, 0)
        XCTAssertEqual(report.dailyActivity.map(\.attempts), Array(repeating: 0, count: 7))
        XCTAssertTrue(report.subjectStats.isEmpty)
        XCTAssertTrue(report.errorDistribution.isEmpty)
        XCTAssertTrue(report.weakKnowledgePoints.isEmpty)
        XCTAssertTrue(report.strengths.isEmpty)
        XCTAssertFalse(report.suggestions.isEmpty)
        XCTAssertTrue(report.insight.contains("还没有学习记录"))
        XCTAssertTrue(report.comparisonText.contains("第一次练习"))
        XCTAssertEqual(report.dailyGoalMinutes, 5, "目标时长最小为 5 分钟")
        XCTAssertEqual(report.masteryRate, 0)
    }

    func testStreakCountsThroughYesterdayAndDropsAfterGap() {
        let now = TestSupport.date(2026, 12, 26, 15)
        let yesterdayOnly = [
            TestSupport.makeAttempt(timestamp: TestSupport.date(2026, 12, 25, 9)),
            TestSupport.makeAttempt(timestamp: TestSupport.date(2026, 12, 24, 9)),
            TestSupport.makeAttempt(timestamp: TestSupport.date(2026, 12, 23, 9))
        ]
        XCTAssertEqual(ReportCalculator.generate(attempts: yesterdayOnly, progress: [], dailyGoalMinutes: 15, now: now, calendar: calendar).streakDays, 3)

        let stale = [TestSupport.makeAttempt(timestamp: TestSupport.date(2026, 12, 23, 9))]
        let staleReport = ReportCalculator.generate(attempts: stale, progress: [], dailyGoalMinutes: 15, now: now, calendar: calendar)
        XCTAssertEqual(staleReport.streakDays, 0, "断签两天后当前连续天数归零")
        XCTAssertEqual(staleReport.totalAttempts, 1, "仍在近 7 天窗口内的记录仍计入统计")
    }

    func testAttemptsOutsideWindowAreIgnoredForWeekTotalsButUsedForStreak() {
        let now = TestSupport.date(2026, 12, 26, 15)
        let attempts = [
            TestSupport.makeAttempt(subject: .biology, correct: true, duration: 600, timestamp: TestSupport.date(2026, 12, 10, 9)),
            TestSupport.makeAttempt(subject: .biology, correct: false, duration: 600, timestamp: TestSupport.date(2026, 12, 19, 23, 59))
        ]
        let report = ReportCalculator.generate(attempts: attempts, progress: [], dailyGoalMinutes: 15, now: now, calendar: calendar)
        XCTAssertEqual(report.totalAttempts, 0)
        XCTAssertEqual(report.totalMinutes, 0)
        XCTAssertEqual(report.subjectStats, [])
        XCTAssertEqual(report.streakDays, 0)
    }

    func testComparisonTextReflectsPreviousWeek() {
        let now = TestSupport.date(2026, 12, 26, 15)
        let previous = (0..<3).map { offset in
            TestSupport.makeAttempt(correct: true, duration: 120, timestamp: TestSupport.date(2026, 12, 15 + offset))
        }
        let current = (0..<5).map { offset in
            TestSupport.makeAttempt(correct: true, duration: 120, timestamp: TestSupport.date(2026, 12, 21 + offset))
        }
        let more = ReportCalculator.generate(attempts: previous + current, progress: [], dailyGoalMinutes: 15, now: now, calendar: calendar)
        XCTAssertTrue(more.comparisonText.contains("多练了 2 题"))

        let fewer = ReportCalculator.generate(attempts: previous, progress: [], dailyGoalMinutes: 15, now: now, calendar: calendar)
        XCTAssertTrue(fewer.comparisonText.contains("少练了 3 题"))

        let equalCurrent = [
            TestSupport.makeAttempt(correct: true, duration: 120, timestamp: TestSupport.date(2026, 12, 25)),
            TestSupport.makeAttempt(correct: true, duration: 120, timestamp: TestSupport.date(2026, 12, 26)),
            TestSupport.makeAttempt(correct: true, duration: 120, timestamp: TestSupport.date(2026, 12, 26, 12))
        ]
        let equal = ReportCalculator.generate(attempts: previous + equalCurrent, progress: [], dailyGoalMinutes: 15, now: now, calendar: calendar)
        XCTAssertTrue(equal.comparisonText.contains("持平"))
    }

    func testHighAccuracyWithoutWeakPointsGetsPositiveInsight() {
        let now = TestSupport.date(2026, 12, 26, 15)
        let attempts = (0..<4).map { offset in
            TestSupport.makeAttempt(questionID: "q\(offset)", subject: .math, correct: true, duration: 180, timestamp: TestSupport.date(2026, 12, 23 + offset))
        }
        let mastered = [TestSupport.makeProgress(id: "q", status: .mastered, errorType: .calculation)]
        let report = ReportCalculator.generate(attempts: attempts, progress: mastered, dailyGoalMinutes: 15, now: now, calendar: calendar)
        XCTAssertTrue(report.errorDistribution.isEmpty)
        XCTAssertTrue(report.weakKnowledgePoints.isEmpty)
        XCTAssertTrue(report.insight.contains("正确率 100%"))
        XCTAssertTrue(report.strengths.contains { $0.contains("100%") })
        XCTAssertTrue(report.strengths.contains { $0.contains("掌握 1 道错题") })
        XCTAssertFalse(report.suggestions.isEmpty)
    }
}
