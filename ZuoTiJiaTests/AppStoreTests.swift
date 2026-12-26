import XCTest
import ZuoTiJiaCore
@testable import ZuoTiJia

@MainActor
final class AppStoreTests: XCTestCase {
    private let calendar = TestSupport.calendar

    private func makeStore() -> AppStore {
        let store = AppStore(inMemory: true)
        store.bootstrap(now: TestSupport.date(2026, 12, 20, 9))
        return store
    }

    private func onboard(_ store: AppStore, grade: Int = 7, goal: Int = 15) {
        store.completeOnboarding(
            displayName: "小测",
            grade: grade,
            dailyGoalMinutes: goal,
            preferredSubjects: [.math, .chinese, .english],
            now: TestSupport.date(2026, 12, 20, 9, 30)
        )
    }

    private func fraction() -> Question {
        SeedLibrary.bundled.question(id: "math-fraction-add")!
    }

    private func linear() -> Question {
        SeedLibrary.bundled.question(id: "math-linear-equation")!
    }

    // MARK: - Profile

    func testBootstrapCreatesOneIncompleteProfile() {
        let store = AppStore(inMemory: true)
        XCTAssertNil(store.profile)
        let now = TestSupport.date(2026, 12, 20, 9)
        store.bootstrap(now: now)
        XCTAssertEqual(store.profile?.hasCompletedOnboarding, false)
        XCTAssertEqual(store.profile?.grade, 7)
        XCTAssertEqual(store.profileSnapshot.preferredSubjects, Subject.defaultSelection)
        let id = store.profile?.id
        store.bootstrap(now: now)
        XCTAssertEqual(store.profile?.id, id)
        XCTAssertNil(store.lastError)
    }

    func testCompleteOnboardingSanitizesInput() {
        let store = makeStore()
        store.completeOnboarding(displayName: "   ", grade: 99, dailyGoalMinutes: 1, preferredSubjects: [], now: TestSupport.date(2026, 12, 20, 9, 30))
        let snapshot = store.profileSnapshot
        XCTAssertEqual(snapshot.displayName, "同学")
        XCTAssertEqual(snapshot.grade, 12)
        XCTAssertEqual(snapshot.dailyGoalMinutes, 5)
        XCTAssertEqual(snapshot.preferredSubjects, Subject.defaultSelection)
        XCTAssertEqual(store.profile?.hasCompletedOnboarding, true)
        XCTAssertNil(store.lastError)
    }

    func testUpdateProfileKeepsOneProfileAndOrderedSubjects() {
        let store = makeStore()
        onboard(store)
        store.updateProfile(displayName: "  小禾苗  ", grade: 0, dailyGoalMinutes: 500, preferredSubjects: [.english, .math, .english], now: TestSupport.date(2026, 12, 21, 9))
        let snapshot = store.profileSnapshot
        XCTAssertEqual(snapshot.displayName, "小禾苗")
        XCTAssertEqual(snapshot.grade, 1)
        XCTAssertEqual(snapshot.dailyGoalMinutes, 180)
        XCTAssertEqual(snapshot.preferredSubjects, [.math, .english], "按学科目录顺序保存并去重")
        XCTAssertEqual(store.profile?.hasCompletedOnboarding, true)
    }

    // MARK: - Core loop

    func testWrongAnswerWithAttributionCreatesAttemptAndScheduledMistake() {
        let store = makeStore()
        onboard(store)
        let now = TestSupport.date(2026, 12, 26, 16, 0)
        let question = fraction()
        let attempt = store.recordAttempt(
            question: question,
            isCorrect: false,
            skipped: false,
            usedHints: 1,
            errorType: .concept,
            durationSeconds: 42,
            source: .tutor,
            now: now
        )
        let progress = store.recordMistake(question: question, errorType: .concept, note: "  通分后只加了分子  ", now: now, calendar: calendar)

        XCTAssertEqual(store.attempts.count, 1)
        XCTAssertEqual(attempt.errorType, .concept)
        XCTAssertEqual(attempt.usedHints, 1)
        XCTAssertEqual(store.progress.count, 1)
        XCTAssertEqual(store.attempts(for: question.id).count, 1)

        let entity = try! XCTUnwrap(progress)
        XCTAssertEqual(entity.id, question.id)
        XCTAssertEqual(entity.status, .learning)
        XCTAssertEqual(entity.correctStreak, 0)
        XCTAssertEqual(entity.wrongCount, 1)
        XCTAssertEqual(entity.intervalIndex, 0)
        XCTAssertEqual(entity.errorType, .concept)
        XCTAssertEqual(entity.errorNote, "通分后只加了分子")
        XCTAssertEqual(entity.nextReviewAt, TestSupport.date(2026, 12, 27, 0))
        XCTAssertEqual(entity.question?.stem, question.stem)
        XCTAssertTrue(entity.inMistakeBook)
        XCTAssertFalse(store.dueProgress(now: now, calendar: calendar).contains { $0.id == question.id })
        XCTAssertEqual(store.dueProgress(now: TestSupport.date(2026, 12, 27, 8), calendar: calendar).map(\.id), [question.id])

        let report = store.weeklyReport(now: now, calendar: calendar)
        XCTAssertEqual(report.totalAttempts, 1)
        XCTAssertEqual(report.correctAttempts, 0)
        XCTAssertEqual(report.masteredCount, 0)
        XCTAssertEqual(report.errorDistribution.first?.errorType, .concept)
        XCTAssertEqual(store.dailyPlan(now: now, calendar: calendar).dueReviewIDs, [])
        XCTAssertEqual(store.dailyPlan(now: TestSupport.date(2026, 12, 27, 8), calendar: calendar).dueReviewIDs, [question.id])
        XCTAssertNil(store.lastError)
    }

    func testThreeCorrectReviewsMasterMistakeAndAdvanceSchedule() {
        let store = makeStore()
        onboard(store)
        let q = fraction()
        let t0 = TestSupport.date(2026, 12, 26, 16)
        _ = store.recordMistake(question: q, errorType: .concept, now: t0, calendar: calendar)

        let firstDate = TestSupport.date(2026, 12, 27, 9)
        XCTAssertEqual(store.applyCorrectIfTracked(questionID: q.id, now: firstDate, calendar: calendar), .reviewing)
        var entity = store.progress(for: q.id)!
        XCTAssertEqual(entity.correctStreak, 1)
        XCTAssertEqual(entity.intervalIndex, 1)
        XCTAssertEqual(entity.nextReviewAt, TestSupport.date(2026, 12, 30, 0))
        XCTAssertEqual(entity.status, .reviewing)

        let secondDate = TestSupport.date(2026, 12, 30, 9)
        XCTAssertEqual(store.applyCorrectIfTracked(questionID: q.id, now: secondDate, calendar: calendar), .reviewing)
        entity = store.progress(for: q.id)!
        XCTAssertEqual(entity.correctStreak, 2)
        XCTAssertEqual(entity.nextReviewAt, TestSupport.date(2027, 1, 6, 0))

        let thirdDate = TestSupport.date(2027, 1, 6, 9)
        XCTAssertEqual(store.applyCorrectIfTracked(questionID: q.id, now: thirdDate, calendar: calendar), .mastered)
        entity = store.progress(for: q.id)!
        XCTAssertEqual(entity.correctStreak, 3)
        XCTAssertEqual(entity.status, .mastered)
        XCTAssertEqual(entity.nextReviewAt, TestSupport.date(2027, 1, 20, 0))

        let report = store.weeklyReport(now: thirdDate, calendar: calendar)
        XCTAssertEqual(report.masteredCount, 1)
        XCTAssertTrue(report.errorDistribution.isEmpty, "已掌握错题不计入当前错因分布")
        XCTAssertTrue(report.weakKnowledgePoints.isEmpty)

        // 未收录为错题的题目答对后不会凭空创建错题。
        XCTAssertNil(store.applyCorrectIfTracked(questionID: "not-tracked", now: thirdDate, calendar: calendar))
        XCTAssertNil(store.progress(for: "not-tracked"))
    }

    func testWrongAgainResetsMasteryAndUpdatesCause() {
        let store = makeStore()
        onboard(store)
        let q = fraction()
        let t0 = TestSupport.date(2026, 12, 26, 16)
        _ = store.recordMistake(question: q, errorType: .concept, note: "最初的想法", now: t0, calendar: calendar)
        _ = store.applyCorrectIfTracked(questionID: q.id, now: TestSupport.date(2026, 12, 27, 9), calendar: calendar)
        _ = store.applyCorrectIfTracked(questionID: q.id, now: TestSupport.date(2026, 12, 30, 9), calendar: calendar)
        _ = store.applyCorrectIfTracked(questionID: q.id, now: TestSupport.date(2027, 1, 6, 9), calendar: calendar)
        XCTAssertEqual(store.progress(for: q.id)?.status, .mastered)

        let retryDate = TestSupport.date(2027, 1, 10, 10)
        _ = store.recordAttempt(question: q, isCorrect: false, errorType: .calculation, durationSeconds: 35, source: .review, isReview: true, now: retryDate)
        _ = store.recordMistake(question: q, errorType: .calculation, note: "   ", now: retryDate, calendar: calendar)
        let entity = store.progress(for: q.id)!
        XCTAssertEqual(entity.status, .learning)
        XCTAssertEqual(entity.correctStreak, 0)
        XCTAssertEqual(entity.intervalIndex, 0)
        XCTAssertEqual(entity.wrongCount, 2)
        XCTAssertEqual(entity.errorType, .calculation)
        XCTAssertEqual(entity.errorNote, "最初的想法", "空说明不应覆盖原有备注")
        XCTAssertEqual(entity.nextReviewAt, TestSupport.date(2027, 1, 11, 0))
        XCTAssertEqual(store.attempts(for: q.id).count, 1)
    }

    func testSkipAttemptIsRecordedAsIncorrectSkipped() {
        let store = makeStore()
        onboard(store)
        let q = fraction()
        let now = TestSupport.date(2026, 12, 26, 16)
        let attempt = store.recordAttempt(question: q, isCorrect: false, skipped: true, errorType: .method, durationSeconds: 12, source: .tutor, now: now)
        XCTAssertTrue(attempt.skipped)
        XCTAssertFalse(attempt.isCorrect)
        let report = store.weeklyReport(now: now, calendar: calendar)
        XCTAssertEqual(report.totalAttempts, 1)
        XCTAssertEqual(report.correctAttempts, 0)
    }

    func testEditCauseRemoveProgressAndClearLearningData() {
        let store = makeStore()
        onboard(store)
        let q = fraction()
        let now = TestSupport.date(2026, 12, 26, 16)
        _ = store.recordAttempt(question: q, isCorrect: false, errorType: .concept, durationSeconds: 30, source: .tutor, now: now)
        _ = store.recordMistake(question: q, errorType: .concept, note: "旧说明", now: now, calendar: calendar)
        store.setErrorType(progressID: q.id, errorType: .reading, note: "  看错了单位  ", now: now)
        XCTAssertEqual(store.progress(for: q.id)?.errorType, .reading)
        XCTAssertEqual(store.progress(for: q.id)?.errorNote, "看错了单位")

        store.setErrorType(progressID: "missing", errorType: .method, note: "x")
        XCTAssertEqual(store.progress.count, 1)

        store.removeProgress(id: q.id)
        XCTAssertNil(store.progress(for: q.id))
        XCTAssertEqual(store.attempts.count, 1, "移除错题不会删除已发生的作答记录")
        store.removeProgress(id: "missing")

        _ = store.recordMistake(question: linear(), errorType: .method, now: now, calendar: calendar)
        store.addTask(title: "数学作业", subject: .math, now: now)
        _ = store.appendChatMessage(questionKey: q.id, role: .user, content: "追问", now: now)
        store.clearLearningData()
        XCTAssertTrue(store.attempts.isEmpty)
        XCTAssertTrue(store.progress.isEmpty)
        XCTAssertTrue(store.tasks.isEmpty)
        XCTAssertTrue(store.messages(for: q.id).isEmpty)
        XCTAssertEqual(store.profile?.hasCompletedOnboarding, true, "清空学习记录保留档案")
        XCTAssertEqual(store.profileSnapshot.displayName, "小测")
        XCTAssertNil(store.lastError)
    }

    func testResetAllReturnsToFreshInstallState() {
        let store = makeStore()
        onboard(store)
        let now = TestSupport.date(2026, 12, 26, 16)
        _ = store.recordMistake(question: fraction(), errorType: .concept, now: now, calendar: calendar)
        store.addTask(title: "作业", subject: .math, now: now)
        _ = store.appendChatMessage(questionKey: "q", role: .assistant, content: "回答", now: now)

        store.resetAll(now: now)
        XCTAssertEqual(store.profile?.hasCompletedOnboarding, false)
        XCTAssertTrue(store.attempts.isEmpty)
        XCTAssertTrue(store.progress.isEmpty)
        XCTAssertTrue(store.tasks.isEmpty)
        XCTAssertTrue(store.messages(for: "q").isEmpty)
        XCTAssertEqual(store.profileSnapshot.grade, 7)
        XCTAssertEqual(store.profileSnapshot.dailyGoalMinutes, 15)
        XCTAssertNil(store.lastError)
    }

    // MARK: - Tasks, chat, export

    func testHomeworkTaskLifecycle() {
        let store = makeStore()
        let now = TestSupport.date(2026, 12, 26, 16)
        store.addTask(title: "   ", subject: .math, now: now)
        XCTAssertTrue(store.tasks.isEmpty)
        store.addTask(title: "  数学练习册 P32  ", subject: .math, now: now)
        store.addTask(title: "背诵古诗", subject: .chinese, now: now.addingTimeInterval(10))
        XCTAssertEqual(store.tasks.map(\.title), ["数学练习册 P32", "背诵古诗"])
        let first = store.tasks[0]
        store.toggleTask(id: first.id, now: now.addingTimeInterval(60))
        XCTAssertTrue(store.tasks[0].isDone)
        XCTAssertEqual(store.tasks[0].completedAt, now.addingTimeInterval(60))
        store.toggleTask(id: first.id, now: now.addingTimeInterval(120))
        XCTAssertFalse(store.tasks[0].isDone)
        XCTAssertNil(store.tasks[0].completedAt)
        store.deleteTask(id: first.id)
        XCTAssertEqual(store.tasks.map(\.title), ["背诵古诗"])
        store.toggleTask(id: UUID(), now: now)
        store.deleteTask(id: UUID())
        XCTAssertNil(store.lastError)
    }

    func testChatPersistenceIsScopedByQuestionAndOrdered() {
        let store = makeStore()
        let t0 = TestSupport.date(2026, 12, 26, 16)
        _ = store.appendChatMessage(questionKey: "q1", role: .user, content: "第一句", now: t0)
        _ = store.appendChatMessage(questionKey: "q1", role: .assistant, content: "第二句", now: t0.addingTimeInterval(2))
        _ = store.appendChatMessage(questionKey: "q1", role: .user, content: "中间插入", now: t0.addingTimeInterval(1))
        _ = store.appendChatMessage(questionKey: "q2", role: .user, content: "另一题", now: t0.addingTimeInterval(3))
        XCTAssertEqual(store.messages(for: "q1").map(\.content), ["第一句", "中间插入", "第二句"])
        XCTAssertEqual(store.messages(for: "q2").map(\.content), ["另一题"])
        store.clearChat(for: "q1")
        XCTAssertTrue(store.messages(for: "q1").isEmpty)
        XCTAssertEqual(store.messages(for: "q2").count, 1)
    }

    func testExportIncludesLearningDataAndNeverSecrets() throws {
        let store = makeStore()
        onboard(store)
        let now = TestSupport.date(2026, 12, 26, 16)
        let q = fraction()
        _ = store.recordAttempt(question: q, isCorrect: false, errorType: .concept, durationSeconds: 30, source: .tutor, now: now)
        _ = store.recordMistake(question: q, errorType: .concept, note: "导出说明", now: now, calendar: calendar)
        store.addTask(title: "数学作业", subject: .math, now: now)
        _ = store.appendChatMessage(questionKey: q.id, role: .assistant, content: "导出对话", now: now)

        let data = try XCTUnwrap(store.makeExportData(now: now))
        let text = try XCTUnwrap(String(data: data, encoding: .utf8))
        XCTAssertFalse(text.contains("apiKey"))
        XCTAssertFalse(text.contains("sk-"))
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(object["app"] as? String, "做题家")
        XCTAssertEqual(object["version"] as? Int, 1)
        XCTAssertNotNil(object["profile"])
        XCTAssertEqual((object["attempts"] as? [[String: Any]])?.count, 1)
        XCTAssertEqual((object["mistakes"] as? [[String: Any]])?.count, 1)
        XCTAssertEqual((object["tasks"] as? [[String: Any]])?.count, 1)
        XCTAssertEqual((object["chatMessages"] as? [[String: Any]])?.count, 1)
        XCTAssertTrue(text.contains("导出说明"))
        XCTAssertTrue(text.contains("导出对话"))
    }

    // MARK: - Demo data

    func testDemoDataCreatesCompleteAndIdempotentClosedLoop() {
        let store = makeStore()
        onboard(store)
        let now = TestSupport.date(2026, 12, 26, 15)
        store.loadDemoData(now: now, calendar: calendar)

        XCTAssertEqual(store.attempts.count, 23)
        XCTAssertEqual(store.progress.count, 7)
        XCTAssertEqual(store.tasks.count, 3)
        XCTAssertEqual(store.tasks.filter(\.isDone).count, 1)
        XCTAssertEqual(store.attemptsToday(now: now, calendar: calendar).count, 4)

        let byID = Dictionary(uniqueKeysWithValues: store.progress.map { ($0.id, $0) })
        XCTAssertEqual(byID["math-fraction-add"]?.status, .mastered)
        XCTAssertEqual(byID["chemistry-reaction"]?.status, .reviewing)
        XCTAssertEqual(byID["math-linear-equation"]?.status, .reviewing)
        XCTAssertEqual(byID["chinese-poem"]?.status, .reviewing)
        XCTAssertEqual(byID["physics-speed"]?.status, .reviewing)
        XCTAssertEqual(byID["english-fill-blank"]?.status, .learning)
        XCTAssertEqual(byID["math-discount"]?.status, .learning)
        XCTAssertEqual(byID["chemistry-reaction"]?.correctStreak, 2)

        let due = store.dueProgress(now: now, calendar: calendar)
        XCTAssertEqual(Set(due.map(\.id)), ["english-fill-blank", "math-discount"])

        let report = store.weeklyReport(now: now, calendar: calendar)
        XCTAssertEqual(report.totalAttempts, 23)
        XCTAssertEqual(report.correctAttempts, 16)
        XCTAssertEqual(report.activeDays, 7)
        XCTAssertEqual(report.streakDays, 7)
        XCTAssertEqual(report.masteredCount, 1)
        XCTAssertEqual(report.reviewingCount, 4)
        XCTAssertEqual(report.learningCount, 2)
        XCTAssertEqual(report.totalMinutes, 44)
        XCTAssertEqual(report.errorDistribution.count, 5)
        XCTAssertFalse(report.strengths.isEmpty)
        XCTAssertFalse(report.suggestions.isEmpty)
        XCTAssertTrue(report.insight.contains("错题") || report.insight.contains("练"))

        let plan = store.dailyPlan(now: now, calendar: calendar)
        XCTAssertEqual(plan.reviewCount, 2)
        XCTAssertEqual(plan.practiceCount, 5)
        XCTAssertEqual(plan.focusSubject, .math)
        XCTAssertEqual(plan.focusKnowledgePoints.count, 2)
        XCTAssertTrue(plan.headline.contains("练熟"))
        XCTAssertTrue(plan.practiceQuestionIDs.allSatisfy { !plan.dueReviewIDs.contains($0) })

        XCTAssertEqual(store.profileSnapshot.displayName, "小测", "载入演示数据不应修改学习档案")
        XCTAssertNil(store.lastError)

        // 再次载入应替换而不是叠加。
        store.loadDemoData(now: now, calendar: calendar)
        XCTAssertEqual(store.attempts.count, 23)
        XCTAssertEqual(store.progress.count, 7)
        XCTAssertEqual(store.tasks.count, 3)
    }
}
