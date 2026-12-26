import XCTest
@testable import ZuoTiJiaCore

final class DailyPlanBuilderTests: XCTestCase {
    private let calendar = TestSupport.calendar
    private let library = SeedLibrary.bundled
    private let now = TestSupport.date(2026, 12, 26, 10, 0)

    private func profile(
        grade: Int = 7,
        goal: Int = 15,
        subjects: [Subject] = [.math, .chinese, .english]
    ) -> ProfileSnapshot {
        ProfileSnapshot(displayName: "测试同学", grade: grade, dailyGoalMinutes: goal, preferredSubjects: subjects)
    }

    func testNoDataCreatesDiagnosticPlanFromPreferredSubject() {
        let plan = DailyPlanBuilder.build(
            profile: profile(),
            progress: [],
            library: library,
            now: now,
            calendar: calendar
        )
        XCTAssertTrue(plan.dueReviewIDs.isEmpty)
        XCTAssertEqual(plan.focusSubject, .math)
        XCTAssertTrue(plan.focusKnowledgePoints.isEmpty)
        XCTAssertEqual(plan.practiceQuestionIDs, [
            "math-linear-equation",
            "math-discount",
            "math-pythagorean",
            "math-fraction-add",
            "math-triangle-area"
        ])
        XCTAssertEqual(plan.practiceCount, 5)
        XCTAssertEqual(plan.reviewCount, 0)
        XCTAssertEqual(plan.totalQuestions, 5)
        XCTAssertEqual(plan.targetMinutes, 15)
        XCTAssertTrue(plan.headline.contains("热身"))
        XCTAssertTrue(plan.reason.contains("5 道数学题"))
        XCTAssertGreaterThan(plan.estimatedMinutes, 0)
        XCTAssertTrue(plan.practiceQuestionIDs.allSatisfy { library.question(id: $0) != nil })
        XCTAssertEqual(Set(plan.practiceQuestionIDs).count, plan.practiceQuestionIDs.count)
    }

    func testDueReviewsAreCappedAndPracticeTargetsWeakestKnowledgePoint() {
        let progress: [ProgressSummary] = [
            TestSupport.makeProgress(
                id: "math-fraction-add", subject: .math, status: .learning, errorType: .calculation,
                knowledgePoints: ["异分母分数加法"], nextReviewAt: TestSupport.date(2026, 12, 25, 0), wrongCount: 2
            ),
            TestSupport.makeProgress(
                id: "chinese-poem", subject: .chinese, status: .learning, errorType: .memory,
                knowledgePoints: ["古诗文默写"], nextReviewAt: TestSupport.date(2026, 12, 26, 0)
            ),
            TestSupport.makeProgress(
                id: "english-present-simple", subject: .english, status: .reviewing, errorType: .concept,
                knowledgePoints: ["一般现在时"], nextReviewAt: TestSupport.date(2026, 12, 28, 0), correctStreak: 1
            ),
            TestSupport.makeProgress(
                id: "science-boiling", subject: .science, status: .mastered, errorType: .memory,
                knowledgePoints: ["水的沸点"], nextReviewAt: TestSupport.date(2026, 12, 24, 0), correctStreak: 3
            ),
            TestSupport.makeProgress(
                id: "physics-speed", subject: .physics, status: .learning, errorType: .calculation,
                knowledgePoints: ["速度计算"], nextReviewAt: TestSupport.date(2026, 12, 27, 0)
            )
        ]
        let plan = DailyPlanBuilder.build(profile: profile(), progress: progress, library: library, now: now, calendar: calendar)

        // 到期的有 3 道（含一道已掌握题的巩固复习），按到期时间排序，未到期的不应出现。
        XCTAssertEqual(plan.dueReviewIDs, ["science-boiling", "math-fraction-add", "chinese-poem"])
        XCTAssertEqual(plan.reviewCount, 3)

        // 未掌握错题数量打平时按学科顺序取数学；数学的薄弱点聚焦到「异分母分数加法」。
        XCTAssertEqual(plan.focusSubject, .math)
        XCTAssertEqual(plan.focusKnowledgePoints, ["异分母分数加法"])
        XCTAssertEqual(plan.practiceCount, 5)
        XCTAssertFalse(plan.practiceQuestionIDs.contains("math-fraction-add"), "已到期的错题不应重复出现在新练里")
        XCTAssertEqual(plan.practiceQuestionIDs.first, "math-fraction-add-v1", "同知识点变式应排在前面")
        XCTAssertFalse(plan.practiceQuestionIDs.contains("science-boiling"), "已掌握题目不应再作为新题练习")
        XCTAssertTrue(plan.headline.contains("异分母分数加法"))
        XCTAssertTrue(plan.reason.contains("3 道到期错题"))
        XCTAssertEqual(Set(plan.dueReviewIDs).intersection(plan.practiceQuestionIDs), [])
        XCTAssertEqual(plan.totalQuestions, 8)
        XCTAssertEqual(plan.estimatedMinutes, 3 * 2 + plan.practiceQuestionIDs.compactMap { library.question(id: $0)?.estimatedMinutes }.reduce(0, +))
    }

    func testDueReviewLimitIsThree() {
        let dueDays = [20, 21, 22, 23, 24]
        let progress = dueDays.enumerated().map { index, day in
            TestSupport.makeProgress(
                id: "m\(index)", subject: .math, status: .learning, errorType: .concept,
                knowledgePoints: ["知识点\(index)"], nextReviewAt: TestSupport.date(2026, 12, day, 0)
            )
        }
        let plan = DailyPlanBuilder.build(profile: profile(), progress: progress, library: library, now: now, calendar: calendar)
        XCTAssertEqual(plan.dueReviewIDs.count, 3)
        XCTAssertEqual(plan.dueReviewIDs, ["m0", "m1", "m2"], "按到期时间从早到晚选取")
    }

    func testNoDueReviewsWithActiveMistakesFocusesOnWeakPoint() {
        let progress = [
            TestSupport.makeProgress(
                id: "chinese-idiom", subject: .chinese, status: .learning, errorType: .memory,
                knowledgePoints: ["字形辨析"], nextReviewAt: TestSupport.date(2026, 12, 30)
            )
        ]
        let plan = DailyPlanBuilder.build(profile: profile(), progress: progress, library: library, now: now, calendar: calendar)
        XCTAssertTrue(plan.dueReviewIDs.isEmpty)
        XCTAssertEqual(plan.focusSubject, .chinese)
        XCTAssertEqual(plan.focusKnowledgePoints, ["字形辨析"])
        XCTAssertEqual(Array(plan.practiceQuestionIDs.prefix(2)), ["chinese-idiom", "chinese-idiom-v1"])
        XCTAssertTrue(plan.headline.contains("字形辨析"))
        XCTAssertFalse(plan.reason.contains("到期错题"))
    }

    func testFallsBackToAnotherSubjectWhenPreferredSubjectIsFullyMastered() {
        let mathIDs = library.questions.filter { $0.subject == .math }.map(\.id)
        let progress = mathIDs.map { id in
            TestSupport.makeProgress(id: id, subject: .math, status: .mastered, errorType: .concept, knowledgePoints: ["已掌握"], nextReviewAt: now)
        }
        let plan = DailyPlanBuilder.build(profile: profile(subjects: [.math]), progress: progress, library: library, now: now, calendar: calendar)
        XCTAssertEqual(plan.focusSubject, .chinese)
        XCTAssertFalse(plan.practiceQuestionIDs.isEmpty)
        XCTAssertTrue(plan.practiceQuestionIDs.allSatisfy { library.question(id: $0)?.subject == .chinese })
        XCTAssertTrue(plan.focusKnowledgePoints.isEmpty, "换了学科后，不应沿用数学的知识点标题")
        XCTAssertEqual(plan.practiceQuestionIDs.count, 4)
        XCTAssertFalse(plan.practiceQuestionIDs.contains("math-linear-equation"))
    }

    func testChineseOnlyProfileGetsChineseDiagnostic() {
        let plan = DailyPlanBuilder.build(profile: profile(subjects: [.chinese]), progress: [], library: library, now: now, calendar: calendar)
        XCTAssertEqual(plan.focusSubject, .chinese)
        XCTAssertEqual(Array(plan.practiceQuestionIDs.prefix(2)), ["chinese-idiom", "chinese-poem"])
        XCTAssertEqual(plan.practiceQuestionIDs.count, 4)
        XCTAssertTrue(plan.reason.contains("4 道语文题"))
    }

    func testPlanIsDeterministicAndTargetsMinimumGoal() {
        let inputProfile = profile(goal: 1)
        let first = DailyPlanBuilder.build(profile: inputProfile, progress: [], library: library, now: now, calendar: calendar)
        let second = DailyPlanBuilder.build(profile: inputProfile, progress: [], library: library, now: now, calendar: calendar)
        XCTAssertEqual(first, second)
        XCTAssertEqual(first.targetMinutes, 5)
    }

    func testEmptyLibraryDoesNotCrash() {
        let plan = DailyPlanBuilder.build(profile: profile(), progress: [], library: SeedLibrary(questions: []), now: now, calendar: calendar)
        XCTAssertTrue(plan.practiceQuestionIDs.isEmpty)
        XCTAssertEqual(plan.totalQuestions, 0)
        XCTAssertEqual(plan.estimatedMinutes, 0)
        XCTAssertTrue(plan.headline.contains("热身"))
        XCTAssertTrue(plan.reason.contains("0 道"))
    }

    func testProfileSnapshotLabels() {
        XCTAssertEqual(ProfileSnapshot(grade: 3).stageName, "小学")
        XCTAssertEqual(ProfileSnapshot(grade: 3).gradeName, "三年级")
        XCTAssertEqual(ProfileSnapshot(grade: 9).stageName, "初中")
        XCTAssertEqual(ProfileSnapshot(grade: 9).gradeName, "九年级")
        XCTAssertEqual(ProfileSnapshot(grade: 10).stageName, "高中")
        XCTAssertEqual(ProfileSnapshot(grade: 10).gradeName, "高一")
        XCTAssertEqual(ProfileSnapshot(grade: 12).gradeName, "高三")
        XCTAssertEqual(ProfileSnapshot(grade: 99).gradeName, "高三")
        XCTAssertEqual(ProfileSnapshot(grade: -2).gradeName, "一年级")
    }
}
