import XCTest
import ZuoTiJiaCore
@testable import ZuoTiJia

@MainActor
final class AppLogicTests: XCTestCase {
    private let calendar = TestSupport.calendar

    // MARK: - Homework splitting

    func testHomeworkSplitterHandlesNumberedQuestions() {
        let text = """
        数学作业
        1. 计算 1/2 + 1/3
        2、解方程 2x + 5 = 17
        (3) 一个三角形的底是 6 厘米，高是 4 厘米
        """
        let blocks = HomeworkQuestionSplitter.split(text)
        XCTAssertEqual(blocks.count, 3)
        XCTAssertTrue(blocks[0].contains("计算 1/2 + 1/3"))
        XCTAssertFalse(blocks[0].contains("解方程"))
        XCTAssertTrue(blocks[1].contains("解方程 2x + 5 = 17"))
        XCTAssertTrue(blocks[2].contains("三角形的底是 6 厘米"))
    }

    func testHomeworkSplitterHandlesChineseBracketMarkers() {
        let blocks = HomeworkQuestionSplitter.split("（1）第一小题内容\n（2）第二小题内容\n第3题 第三小题内容")
        XCTAssertEqual(blocks.count, 3)
        XCTAssertTrue(blocks[0].contains("第一小题内容"))
        XCTAssertTrue(blocks[1].contains("第二小题内容"))
        XCTAssertTrue(blocks[2].contains("第三小题内容"))
    }

    func testHomeworkSplitterFallsBackToParagraphsAndSingleBlock() {
        XCTAssertEqual(HomeworkQuestionSplitter.split(""), [])
        XCTAssertEqual(HomeworkQuestionSplitter.split("   \n\n  "), [])
        let paragraphs = HomeworkQuestionSplitter.split("第一题的内容\n第二行\n\n第二题的内容\n\n\n第三题的内容")
        XCTAssertEqual(paragraphs.count, 3)
        XCTAssertEqual(paragraphs[0], "第一题的内容\n第二行")
        XCTAssertEqual(paragraphs[1], "第二题的内容")
        let single = "一道没有题号的题目\n换行后仍然属于同一题"
        XCTAssertEqual(HomeworkQuestionSplitter.split(single), [single])
        let options = single + "\nA. 选项一 B. 选项二 C. 选项三 D. 选项四"
        XCTAssertEqual(HomeworkQuestionSplitter.split(options).count, 1, "选项行不应被误拆成新题")
    }

    func testHomeworkSplitterCapsAtTwelveItems() {
        let text = (1...15).map { "\($0). 第 \($0) 题的内容" }.joined(separator: "\n")
        let blocks = HomeworkQuestionSplitter.split(text)
        XCTAssertEqual(blocks.count, 12)
        XCTAssertTrue(blocks.last?.contains("第 12 题") ?? false)
    }

    // MARK: - Local follow-up answers

    func testLocalFollowUpAnswerMatchesSeededQuestions() throws {
        let library = SeedLibrary.bundled
        let fraction = try XCTUnwrap(library.question(id: "math-fraction-add"))
        let exact = try XCTUnwrap(TutorChatView.localFollowUpAnswer(for: "为什么要先通分？", question: fraction))
        XCTAssertTrue(exact.contains("分数单位"))
        let withoutPunctuation = try XCTUnwrap(TutorChatView.localFollowUpAnswer(for: "为什么要先通分", question: fraction))
        XCTAssertEqual(withoutPunctuation, exact)
        let fuzzy = try XCTUnwrap(TutorChatView.localFollowUpAnswer(for: "为何要先通分", question: fraction))
        XCTAssertEqual(fuzzy, exact)
        XCTAssertNil(TutorChatView.localFollowUpAnswer(for: "今天天气怎么样", question: fraction))
        XCTAssertNil(TutorChatView.localFollowUpAnswer(for: "   ", question: fraction))

        let noFollowUps = Question(
            id: "no-followups",
            subject: .math,
            grade: 7,
            knowledgePoints: [],
            stem: "题目",
            answer: "1",
            answerKind: .numeric
        )
        XCTAssertNil(TutorChatView.localFollowUpAnswer(for: "怎么想？", question: noFollowUps))

        let guide = LocalGuideBuilder.makeQuestion(text: "一道无法匹配的题", subject: .math, grade: 7)
        XCTAssertNotNil(TutorChatView.localFollowUpAnswer(for: "从哪里开始想？", question: guide))
    }

    // MARK: - AI settings

    func testVolatileAISettingsNeverExposeInvalidConfiguration() {
        let settings = AISettings(isVolatile: true)
        XCTAssertFalse(settings.isConfigured)
        XCTAssertNil(settings.activeConfiguration)
        XCTAssertEqual(settings.modeDescription, "本地引导模式")
        XCTAssertTrue(settings.statusDetail.contains("离线可用"))
        XCTAssertEqual(settings.maskedKey, "未填写")

        settings.apply(provider: .deepseek, baseURLString: " https://api.deepseek.com ", model: " deepseek-chat ", apiKey: " sk-1234567890 ")
        XCTAssertTrue(settings.isConfigured)
        XCTAssertEqual(settings.activeConfiguration?.apiKey, "sk-1234567890")
        XCTAssertEqual(settings.modeDescription, "DeepSeek 老师已连接")
        XCTAssertTrue(settings.statusDetail.contains("deepseek-chat"))
        XCTAssertTrue(settings.statusDetail.contains("api.deepseek.com"))
        XCTAssertEqual(settings.maskedKey, "sk-••••••7890")
        XCTAssertFalse(settings.statusDetail.contains("sk-1234567890"), "状态文案不应泄露完整密钥")

        settings.apply(provider: .custom, baseURLString: "https://proxy.example.com/v1", model: "tutor", apiKey: "")
        XCTAssertTrue(settings.isConfigured, "自定义代理可以不填 Key")
        XCTAssertEqual(settings.modeDescription, "AI 老师已连接")
        XCTAssertEqual(settings.maskedKey, "未填写")

        settings.apply(provider: .custom, baseURLString: "http://example.com/v1", model: "tutor", apiKey: "")
        XCTAssertFalse(settings.isConfigured, "非本机的 HTTP 地址不安全")

        settings.apply(provider: .custom, baseURLString: "http://localhost:8787/v1", model: "tutor", apiKey: "")
        XCTAssertTrue(settings.isConfigured, "本机调试地址允许 HTTP")

        settings.apply(provider: .deepseek, baseURLString: "https://api.deepseek.com", model: "deepseek-chat", apiKey: "")
        XCTAssertFalse(settings.isConfigured, "DeepSeek 直连必须有 Key")
        XCTAssertNil(settings.activeConfiguration)

        settings.apply(provider: .custom, baseURLString: "not a url", model: "tutor", apiKey: "")
        XCTAssertFalse(settings.isConfigured)

        settings.apply(provider: .deepseek, baseURLString: "https://api.deepseek.com", model: "deepseek-chat", apiKey: "sk-abcdefghijklmnop")
        XCTAssertTrue(settings.isConfigured)
        settings.clear()
        XCTAssertFalse(settings.isConfigured)
        XCTAssertEqual(settings.apiKey, "")
        XCTAssertEqual(settings.provider, .deepseek)
        XCTAssertEqual(settings.baseURLString, AIConfiguration.deepSeekBaseURL.absoluteString)
        XCTAssertEqual(settings.model, AIConfiguration.deepSeekModel)
    }

    func testMaskedKeyForShortSecrets() {
        let settings = AISettings(isVolatile: true)
        settings.apply(provider: .deepseek, baseURLString: "https://api.deepseek.com", model: "deepseek-chat", apiKey: "short")
        XCTAssertEqual(settings.maskedKey, "••••••••")
    }

    // MARK: - AppModel flow launchers

    func testAppModelLaunchesTutorHomeworkAndPracticeFlows() throws {
        let store = AppStore(inMemory: true)
        store.bootstrap(now: TestSupport.date(2026, 12, 20, 9))
        store.completeOnboarding(displayName: "小测", grade: 7, dailyGoalMinutes: 15, preferredSubjects: [.math, .chinese, .english], now: TestSupport.date(2026, 12, 20, 9, 30))
        let settings = AISettings(isVolatile: true)
        let model = AppModel(store: store, aiSettings: settings)

        XCTAssertFalse(model.isAIConnected)
        XCTAssertNil(model.makeAIProvider())
        XCTAssertEqual(model.aiModeLabel, "本地引导模式")

        let fraction = try XCTUnwrap(SeedLibrary.bundled.question(id: "math-fraction-add"))
        model.startTutor(question: fraction)
        if case .tutor(let launch) = try XCTUnwrap(model.router.activeFlow) {
            XCTAssertEqual(launch.prefill, .question(fraction))
            XCTAssertEqual(launch.mode, .single)
        } else {
            XCTFail("Expected tutor flow")
        }

        model.router.activeFlow = nil
        model.startTutor(mode: .single, prefill: .text("一道题", .physics))
        if case .tutor(let launch) = try XCTUnwrap(model.router.activeFlow) {
            XCTAssertEqual(launch.prefill, .text("一道题", .physics))
        } else {
            XCTFail("Expected tutor flow")
        }

        model.router.activeFlow = nil
        model.startHomework()
        if case .homework = try XCTUnwrap(model.router.activeFlow) {
            // expected
        } else {
            XCTFail("Expected homework flow")
        }

        model.router.activeFlow = nil
        model.launchSubjectPractice(.biology)
        if case .practice(let launch) = try XCTUnwrap(model.router.activeFlow) {
            XCTAssertEqual(launch.title, "生物专项")
            XCTAssertEqual(launch.items.count, 2)
            XCTAssertEqual(launch.mode, .subject(.biology))
            XCTAssertTrue(launch.items.allSatisfy { $0.source == .practice && !$0.isReview && $0.question.subject == .biology })
        } else {
            XCTFail("Expected practice flow")
        }

        model.router.activeFlow = nil
        let planDate = TestSupport.date(2026, 12, 26, 10)
        model.launchTodayPlan(now: planDate)
        if case .practice(let launch) = try XCTUnwrap(model.router.activeFlow) {
            XCTAssertEqual(launch.title, "今日学习")
            XCTAssertEqual(launch.mode, .today)
            XCTAssertEqual(launch.items.count, 5, "没有错题时应从今日计划的 5 道巩固题开始")
            XCTAssertTrue(launch.items.allSatisfy { $0.source == .practice })
        } else {
            XCTFail("Expected practice flow")
        }

        model.router.activeFlow = nil
        model.launchReview(now: planDate)
        XCTAssertNil(model.router.activeFlow, "没有到期错题时不启动复习")

        let q = fraction
        _ = store.recordMistake(question: q, errorType: .concept, now: TestSupport.date(2026, 12, 25, 16), calendar: calendar)
        model.launchReview(now: TestSupport.date(2026, 12, 26, 10))
        if case .practice(let launch) = try XCTUnwrap(model.router.activeFlow) {
            XCTAssertEqual(launch.title, "错题复习")
            XCTAssertEqual(launch.mode, .review)
            XCTAssertEqual(launch.items.count, 1)
            XCTAssertEqual(launch.items.first?.question.id, q.id)
            XCTAssertEqual(launch.items.first?.source, .review)
            XCTAssertEqual(launch.items.first?.isReview, true)
        } else {
            XCTFail("Expected review flow")
        }

        model.router.activeFlow = nil
        model.launchPracticeOnly(now: TestSupport.date(2026, 12, 26, 10))
        if case .practice(let launch) = try XCTUnwrap(model.router.activeFlow) {
            XCTAssertEqual(launch.title, "专项巩固")
            XCTAssertEqual(launch.mode, .practice)
            XCTAssertEqual(launch.items.count, 5)
        } else {
            XCTFail("Expected practice-only flow")
        }

        settings.apply(provider: .custom, baseURLString: "https://proxy.example.com/v1", model: "tutor", apiKey: "")
        XCTAssertTrue(model.isAIConnected)
        XCTAssertNotNil(model.makeAIProvider())
        XCTAssertEqual(model.aiModeLabel, "AI 老师已连接")
        XCTAssertEqual(model.aiConfiguration?.model, "tutor")
    }

    func testAppModelExtraPracticePrefersDueReview() throws {
        let store = AppStore(inMemory: true)
        store.bootstrap(now: TestSupport.date(2026, 12, 20, 9))
        store.completeOnboarding(grade: 7, dailyGoalMinutes: 15, preferredSubjects: [.math], now: TestSupport.date(2026, 12, 20, 9, 30))
        let model = AppModel(store: store, aiSettings: AISettings(isVolatile: true))
        let q = try XCTUnwrap(SeedLibrary.bundled.question(id: "math-fraction-add"))
        _ = store.recordMistake(question: q, errorType: .concept, now: TestSupport.date(2026, 12, 25, 16), calendar: calendar)

        model.router.activeFlow = nil
        model.launchExtraPractice(now: TestSupport.date(2026, 12, 26, 10))
        if case .practice(let launch) = try XCTUnwrap(model.router.activeFlow) {
            XCTAssertEqual(launch.mode, .review)
            XCTAssertEqual(launch.items.map(\.question.id), [q.id])
        } else {
            XCTFail("Expected review flow")
        }

        model.router.activeFlow = nil
        store.clearLearningData()
        model.launchExtraPractice(now: TestSupport.date(2026, 12, 26, 10))
        if case .practice(let launch) = try XCTUnwrap(model.router.activeFlow) {
            XCTAssertEqual(launch.mode, .subject(.math), "没有到期错题时再练一组进入当前重点学科专项")
            XCTAssertEqual(launch.items.count, 5)
        } else {
            XCTFail("Expected subject practice flow")
        }
    }
}
