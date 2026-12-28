import XCTest
import ZuoTiJiaCore
@testable import ZuoTiJia

@MainActor
final class SolveModelTests: XCTestCase {
    private let calendar = TestSupport.calendar
    private let now = TestSupport.date(2026, 12, 26, 10)

    private func makeApp() -> (AppModel, AppStore) {
        let store = AppStore(inMemory: true)
        store.bootstrap(now: TestSupport.date(2026, 12, 20, 9))
        store.completeOnboarding(
            displayName: "小测",
            grade: 7,
            dailyGoalMinutes: 15,
            preferredSubjects: [.math, .chinese, .english],
            now: TestSupport.date(2026, 12, 20, 9, 30)
        )
        let model = AppModel(store: store, aiSettings: AISettings(isVolatile: true))
        return (model, store)
    }

    private func launch(
        _ question: Question,
        source: AttemptSource = .tutor,
        isReview: Bool = false,
        allowsVariant: Bool = true,
        finishTitle: String = "完成"
    ) -> SolveLaunch {
        SolveLaunch(question: question, source: source, isReview: isReview, modeTitle: "测试", allowsVariant: allowsVariant, finishTitle: finishTitle)
    }

    private func makeModel(_ question: Question, launch: SolveLaunch? = nil) -> SolveModel {
        SolveModel(launch: launch ?? self.launch(question), library: .bundled, now: now)
    }

    func testCorrectFirstAttemptExplainsAndRecordsWithoutCreatingMistake() async throws {
        let (app, store) = makeApp()
        let question = try XCTUnwrap(SeedLibrary.bundled.question(id: "math-fraction-add"))
        let model = makeModel(question)

        model.response = " 5/6 "
        XCTAssertTrue(model.canSubmit)
        await model.submit(app: app, now: now.addingTimeInterval(20))

        XCTAssertEqual(model.phase, .explanation)
        XCTAssertEqual(model.outcome, SolveOutcome(questionID: question.id, isCorrect: true, skipped: false, wasTracked: false))
        XCTAssertEqual(model.gradeResult?.correctness, .correct)
        XCTAssertTrue(model.statusMessage?.contains("答对了") ?? false)
        XCTAssertEqual(store.attempts.count, 1)
        XCTAssertEqual(store.attempts.first?.isCorrect, true)
        XCTAssertEqual(store.attempts.first?.source, .tutor)
        XCTAssertEqual(store.attempts.first?.durationSeconds ?? 0, 20, accuracy: 0.01)
        XCTAssertNil(store.progress(for: question.id), "首次答对不应创建错题")
        XCTAssertTrue(model.explanationTextForSpeech.contains("参考答案"))
    }

    func testWrongAnswerAttributionAndVariantLoop() async throws {
        let (app, store) = makeApp()
        let question = try XCTUnwrap(SeedLibrary.bundled.question(id: "math-fraction-add"))
        let model = makeModel(question)
        model.response = "2/5"
        await model.submit(app: app, now: now.addingTimeInterval(15))

        XCTAssertEqual(model.phase, .attributing)
        XCTAssertEqual(model.selectedErrorType, .concept, "命中常见错误时应自动建议概念不清，且学生可以修改")
        XCTAssertEqual(model.suggestion?.source, .rule)
        XCTAssertNotNil(model.suggestion?.explanation)
        XCTAssertTrue(store.attempts.isEmpty, "确认错因前不应提前记录")
        XCTAssertNil(store.progress(for: question.id))

        model.selectedErrorType = .reading
        model.errorNote = "  看漏了分母不同  "
        model.confirmAttribution(app: app, now: now.addingTimeInterval(25))

        XCTAssertEqual(model.phase, .explanation)
        XCTAssertEqual(model.outcome?.isCorrect, false)
        XCTAssertTrue(model.statusMessage?.contains("已收进错题本") ?? false)
        XCTAssertEqual(store.attempts.count, 1)
        XCTAssertEqual(store.attempts.first?.errorType, .reading)
        XCTAssertEqual(store.attempts.first?.usedHints, 0)
        let progress = try XCTUnwrap(store.progress(for: question.id))
        XCTAssertEqual(progress.status, .learning)
        XCTAssertEqual(progress.errorType, .reading)
        XCTAssertEqual(progress.errorNote, "看漏了分母不同")
        XCTAssertEqual(progress.wrongCount, 1)

        // 确认错因重复调用不应重复记录。
        model.confirmAttribution(app: app, now: now.addingTimeInterval(30))
        XCTAssertEqual(store.attempts.count, 1)
        XCTAssertEqual(store.progress(for: question.id)?.wrongCount, 1)

        // 练一道同类题：应切换到同知识点的内置变式，并重置作答状态。
        await model.loadVariant(app: app, now: now.addingTimeInterval(40))
        XCTAssertEqual(model.question.id, "math-fraction-add-v1")
        XCTAssertEqual(model.question.origin, .curatedVariant)
        XCTAssertEqual(model.rootQuestionID, "math-fraction-add")
        XCTAssertEqual(model.launch.source, .variant)
        XCTAssertEqual(model.phase, .answering)
        XCTAssertEqual(model.response, "")
        XCTAssertEqual(model.revealedHints, 0)
        XCTAssertNil(model.outcome)
        XCTAssertNil(model.statusMessage)
        XCTAssertNil(model.variantError)

        // 没有 AI 时，内置变式练完后应诚实提示，而不是编造新题。
        await model.loadVariant(app: app, now: now.addingTimeInterval(50))
        XCTAssertEqual(model.question.id, "math-fraction-add-v1")
        XCTAssertTrue(model.variantError?.contains("内置同类题已经练完") ?? false)
        XCTAssertFalse(model.isPreparingVariant)
    }

    func testHintLadderRevealsProgressively() throws {
        let (_, _) = makeApp()
        let question = try XCTUnwrap(SeedLibrary.bundled.question(id: "math-fraction-add"))
        let model = makeModel(question)
        XCTAssertEqual(model.visibleHints, [])
        XCTAssertTrue(model.hasMoreHints)

        XCTAssertTrue(model.revealNextHint())
        XCTAssertEqual(model.visibleHints, [question.hints[0]])
        XCTAssertEqual(model.revealedHints, 1)
        XCTAssertTrue(model.revealNextHint())
        XCTAssertTrue(model.revealNextHint())
        XCTAssertEqual(model.visibleHints.count, 3)
        XCTAssertFalse(model.hasMoreHints)
        XCTAssertFalse(model.revealNextHint(), "提示全部给出后不应继续增加")
        XCTAssertEqual(model.revealedHints, 3)
    }

    func testSkipThenAttributionRecordsSkippedAttempt() async throws {
        let (app, store) = makeApp()
        let question = try XCTUnwrap(SeedLibrary.bundled.question(id: "math-linear-equation"))
        let model = makeModel(question)
        _ = model.revealNextHint()
        model.response = "6"

        model.skipAndExplain()
        XCTAssertEqual(model.phase, .attributing)
        XCTAssertTrue(model.wasSkipped)
        XCTAssertEqual(model.selectedErrorType, .method, "没有作答时默认建议方法不会")
        XCTAssertNotNil(model.suggestion)
        XCTAssertTrue(store.attempts.isEmpty)

        model.confirmAttribution(app: app, now: now.addingTimeInterval(12))
        XCTAssertEqual(model.phase, .explanation)
        XCTAssertEqual(model.outcome?.isCorrect, false)
        XCTAssertEqual(model.outcome?.skipped, true)
        XCTAssertTrue(model.statusMessage?.contains("没关系") ?? false)
        XCTAssertEqual(store.attempts.count, 1)
        XCTAssertEqual(store.attempts.first?.skipped, true)
        XCTAssertEqual(store.attempts.first?.isCorrect, false)
        XCTAssertEqual(store.attempts.first?.usedHints, 1, "看解析前用过的提示次数应被记录")
        XCTAssertEqual(store.attempts.first?.errorType, .method)
        XCTAssertEqual(store.progress(for: question.id)?.status, .learning)
        XCTAssertEqual(store.attempts.first?.durationSeconds ?? 0, 12, accuracy: 0.01)
    }

    func testLocalGuideUsesSelfAssessmentForCorrectAndWrongPaths() async throws {
        let (app, store) = makeApp()

        // 路径一：本地引导 → 自查答对
        let guideA = LocalGuideBuilder.makeQuestion(text: "为什么天空是蓝色的？", subject: .science, grade: 7)
        let modelA = makeModel(guideA)
        modelA.response = "太阳光中的蓝光更容易被空气散射。"
        await modelA.submit(app: app, now: now.addingTimeInterval(30))
        XCTAssertEqual(modelA.phase, .selfAssess, "本地引导没有标准答案，应先自查")
        XCTAssertEqual(modelA.inputMode, .freeResponse)
        modelA.confirmSelfAssess(understood: true, app: app, now: now.addingTimeInterval(40))
        XCTAssertEqual(modelA.phase, .explanation)
        XCTAssertEqual(modelA.outcome?.isCorrect, true)
        XCTAssertTrue(modelA.statusMessage?.contains("自查") ?? false)
        XCTAssertNil(store.progress(for: guideA.id), "自查答对不应创建错题")
        XCTAssertEqual(store.attempts.count, 1)
        XCTAssertEqual(store.attempts.first?.isCorrect, true)

        // 路径二：本地引导 → 自查不会 → 归因 → 进入错题本
        let guideB = LocalGuideBuilder.makeQuestion(text: "请解释一下浮力产生的原因。", subject: .physics, grade: 7)
        let modelB = makeModel(guideB)
        modelB.response = "不太确定"
        await modelB.submit(app: app, now: now.addingTimeInterval(50))
        XCTAssertEqual(modelB.phase, .selfAssess)
        modelB.confirmSelfAssess(understood: false, app: app, now: now.addingTimeInterval(55))
        XCTAssertEqual(modelB.phase, .attributing)
        XCTAssertEqual(modelB.selectedErrorType, .method)
        modelB.confirmAttribution(app: app, now: now.addingTimeInterval(60))
        XCTAssertEqual(modelB.phase, .explanation)
        XCTAssertEqual(modelB.outcome?.isCorrect, false)
        XCTAssertEqual(store.progress(for: guideB.id)?.status, .learning)
        XCTAssertEqual(store.attempts.count, 2)
        XCTAssertEqual(store.attempts.last?.isCorrect, false)

        // 重复确认自查结果不应重复记录。
        modelB.confirmSelfAssess(understood: false, app: app, now: now.addingTimeInterval(70))
        XCTAssertEqual(store.attempts.count, 2)
    }

    func testAIGeneratedFreeResponseWithoutAIAsksForSelfAssessment() async throws {
        let (app, store) = makeApp()
        let free = Question(
            id: "ai-free-1",
            subject: .chinese,
            grade: 7,
            knowledgePoints: ["表达"],
            stem: "结合生活谈谈你对这句话的理解。",
            answer: "",
            answerKind: .freeResponse,
            hints: ["先说说句子的意思"],
            steps: [SolutionStep(title: "审题", detail: "先明确观点，再举一个例子。")],
            rubric: ["观点明确", "例子贴合"],
            origin: .aiPrepared,
            sourceLabel: "AI 老师解析"
        )
        let model = makeModel(free)
        model.response = "我的理解是……"
        await model.submit(app: app, now: now.addingTimeInterval(20))
        XCTAssertEqual(model.phase, .selfAssess)
        XCTAssertTrue(model.evaluationNote?.contains("没有可用的 AI 老师") ?? false)
        XCTAssertEqual(model.selfAssessChecklist, ["观点明确", "例子贴合"])
        XCTAssertTrue(store.attempts.isEmpty)
    }

    func testThirdTrackedCorrectAnswerMastersMistake() async throws {
        let (app, store) = makeApp()
        let question = try XCTUnwrap(SeedLibrary.bundled.question(id: "math-fraction-add"))
        _ = store.recordAttempt(question: question, isCorrect: false, errorType: .concept, durationSeconds: 30, source: .tutor, now: TestSupport.date(2026, 12, 20, 16))
        _ = store.recordMistake(question: question, errorType: .concept, now: TestSupport.date(2026, 12, 20, 16), calendar: calendar)
        _ = store.applyCorrectIfTracked(questionID: question.id, now: TestSupport.date(2026, 12, 21, 9), calendar: calendar)
        _ = store.applyCorrectIfTracked(questionID: question.id, now: TestSupport.date(2026, 12, 24, 9), calendar: calendar)
        XCTAssertEqual(store.progress(for: question.id)?.correctStreak, 2)

        let model = makeModel(question, launch: launch(question, source: .review, isReview: true, allowsVariant: false, finishTitle: "完成练习"))
        model.response = "5/6"
        await model.submit(app: app, now: now.addingTimeInterval(10))

        XCTAssertEqual(model.phase, .explanation)
        XCTAssertEqual(model.outcome?.wasTracked, true)
        XCTAssertTrue(model.statusMessage?.contains("已掌握") ?? false)
        XCTAssertEqual(store.progress(for: question.id)?.status, .mastered)
        XCTAssertEqual(store.progress(for: question.id)?.correctStreak, 3)
        XCTAssertEqual(store.attempts(for: question.id).count, 2, "应包含最初的错题尝试与本次复习")
        XCTAssertEqual(store.attempts(for: question.id).first?.isReview, true)
        XCTAssertEqual(store.attempts(for: question.id).first?.source, .review)
        XCTAssertEqual(store.attempts(for: question.id).first?.isCorrect, true)
    }

    func testWrongAgainAfterTwoCorrectReviewsResetsProgress() async throws {
        let (app, store) = makeApp()
        let question = try XCTUnwrap(SeedLibrary.bundled.question(id: "math-linear-equation"))
        _ = store.recordMistake(question: question, errorType: .method, now: TestSupport.date(2026, 12, 20, 16), calendar: calendar)
        _ = store.applyCorrectIfTracked(questionID: question.id, now: TestSupport.date(2026, 12, 21, 9), calendar: calendar)
        _ = store.applyCorrectIfTracked(questionID: question.id, now: TestSupport.date(2026, 12, 24, 9), calendar: calendar)
        XCTAssertEqual(store.progress(for: question.id)?.correctStreak, 2)

        let model = makeModel(question, launch: launch(question, source: .review, isReview: true, allowsVariant: false))
        model.response = "12"
        await model.submit(app: app, now: now.addingTimeInterval(10))
        XCTAssertEqual(model.phase, .attributing)
        XCTAssertEqual(model.selectedErrorType, .method)
        model.confirmAttribution(app: app, now: now.addingTimeInterval(20))

        let entity = try XCTUnwrap(store.progress(for: question.id))
        XCTAssertEqual(entity.status, .learning)
        XCTAssertEqual(entity.correctStreak, 0)
        XCTAssertEqual(entity.wrongCount, 2)
        let localCalendar = Calendar.current
        let expectedNext = localCalendar.date(byAdding: .day, value: 1, to: localCalendar.startOfDay(for: now.addingTimeInterval(20)))
        XCTAssertEqual(entity.nextReviewAt, expectedNext)
        XCTAssertEqual(store.attempts(for: question.id).count, 1)
        XCTAssertEqual(store.attempts(for: question.id).first?.isReview, true)
    }

    func testVariantAnsweringUsesVariantAsIndependentMistake() async throws {
        let (app, store) = makeApp()
        let question = try XCTUnwrap(SeedLibrary.bundled.question(id: "math-fraction-add"))
        let model = makeModel(question)
        await model.loadVariant(app: app, now: now)
        let variant = model.question
        XCTAssertEqual(variant.id, "math-fraction-add-v1")
        XCTAssertEqual(model.inputMode, .text)

        model.response = "2/7"
        await model.submit(app: app, now: now.addingTimeInterval(30))
        XCTAssertEqual(model.phase, .attributing)
        model.confirmAttribution(app: app, now: now.addingTimeInterval(35))

        XCTAssertEqual(store.attempts.count, 1)
        XCTAssertEqual(store.attempts.first?.questionID, variant.id)
        XCTAssertEqual(store.attempts.first?.source, .variant)
        XCTAssertEqual(store.progress(for: variant.id)?.subject, .math)
        XCTAssertNil(store.progress(for: question.id), "变式答错不应把母题直接记成错题")
        XCTAssertEqual(store.progress(for: variant.id)?.wrongCount, 1)
    }

    func testEmptyResponseCannotBeSubmitted() async throws {
        let (app, store) = makeApp()
        let question = try XCTUnwrap(SeedLibrary.bundled.question(id: "english-present-simple"))
        let model = makeModel(question)
        XCTAssertEqual(model.inputMode, .singleChoice)
        XCTAssertFalse(model.canSubmit)
        await model.submit(app: app, now: now)
        XCTAssertEqual(model.phase, .answering)
        XCTAssertTrue(store.attempts.isEmpty)

        model.selectOption("B")
        XCTAssertTrue(model.canSubmit)
        XCTAssertEqual(model.effectiveResponse, "B")
        await model.submit(app: app, now: now.addingTimeInterval(10))
        XCTAssertEqual(model.phase, .explanation)
        XCTAssertEqual(store.attempts.first?.isCorrect, true)
    }

    func testFinishWithoutOutcomeFallsBackSafely() throws {
        let (_, _) = makeApp()
        let question = try XCTUnwrap(SeedLibrary.bundled.question(id: "math-fraction-add"))
        let model = makeModel(question)
        XCTAssertNil(model.outcome)
        XCTAssertFalse(model.isCorrectOutcome)
        XCTAssertFalse(model.isIncorrectOutcome)
    }

    func testSolutionOnlyLaunchStartsAtExplanationWithoutRecordingAttempt() async throws {
        let (app, store) = makeApp()
        let question = try XCTUnwrap(SeedLibrary.bundled.question(id: "math-fraction-add"))
        let launch = SolveLaunch(
            question: question,
            source: .tutor,
            isReview: false,
            modeTitle: "AI 搜题",
            allowsVariant: true,
            finishTitle: "完成",
            startInExplanation: true,
            agentNote: "已独立验算 · 置信度 98%"
        )
        XCTAssertTrue(launch.isSolutionOnly)
        let model = makeModel(question, launch: launch)
        XCTAssertEqual(model.phase, .explanation)
        XCTAssertNil(model.outcome, "直接看解析不计入作答")
        XCTAssertEqual(model.statusMessage, "已独立验算 · 置信度 98%")
        await model.submit(app: app, now: now.addingTimeInterval(3))
        XCTAssertTrue(store.attempts.isEmpty, "解析模式不应偷偷写入一次作答记录")
        XCTAssertNil(store.progress(for: question.id))
    }

    func testLocalGuideNeverUsesSolutionOnlyMode() throws {
        let guide = LocalGuideBuilder.makeQuestion(text: "一道本地引导题", subject: .math, grade: 7)
        let launch = SolveLaunch(
            question: guide,
            source: .tutor,
            isReview: false,
            modeTitle: "本地引导",
            allowsVariant: true,
            finishTitle: "完成",
            startInExplanation: true,
            agentNote: nil
        )
        XCTAssertFalse(launch.isSolutionOnly, "没有标准答案的本地引导题必须走思考/自查流程")
        let model = makeModel(guide, launch: launch)
        XCTAssertEqual(model.phase, .answering)
    }
}
