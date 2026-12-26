import XCTest
@testable import ZuoTiJiaCore

final class ModelCoverageTests: XCTestCase {
    func testSubjectMetadataIsComplete() {
        XCTAssertEqual(Subject.allCases.count, 10)
        XCTAssertEqual(Subject.defaultSelection, [.math, .chinese, .english])
        XCTAssertEqual(Subject.allSelection, Subject.allCases)
        XCTAssertEqual(Subject.math.displayName, "数学")
        XCTAssertEqual(Subject.politics.displayName, "道德与法治")
        XCTAssertEqual(Subject.politics.shortName, "道法")
        XCTAssertEqual(Subject.politics.displayName, "道德与法治")
        XCTAssertEqual(Subject.math.shortName, "数学")
        XCTAssertEqual(Subject.math.id, "math")
        for subject in Subject.allCases {
            XCTAssertFalse(subject.displayName.isEmpty)
            XCTAssertFalse(subject.shortName.isEmpty)
            XCTAssertFalse(subject.symbolName.isEmpty)
            XCTAssertEqual(subject.id, subject.rawValue)
            let data = try! JSONEncoder().encode(subject)
            XCTAssertEqual(try! JSONDecoder().decode(Subject.self, from: data), subject)
        }
    }

    func testErrorTypeMetadataAndLooseParsing() {
        XCTAssertEqual(ErrorType.allCases.count, 6)
        XCTAssertEqual(ErrorType.concept.displayName, "概念不清")
        XCTAssertEqual(ErrorType.method.displayName, "方法不会")
        XCTAssertEqual(ErrorType.calculation.displayName, "计算失误")
        XCTAssertEqual(ErrorType.reading.displayName, "审题遗漏")
        XCTAssertEqual(ErrorType.steps.displayName, "步骤不完整")
        XCTAssertEqual(ErrorType.memory.displayName, "记忆模糊")
        for type in ErrorType.allCases {
            XCTAssertFalse(type.summary.isEmpty)
            XCTAssertFalse(type.suggestion.isEmpty)
            XCTAssertFalse(type.symbolName.isEmpty)
            XCTAssertEqual(type.id, type.rawValue)
        }
        let aliases: [(String, ErrorType)] = [
            ("concept", .concept), ("conceptual", .concept), ("concept_unclear", .concept), ("概念不清", .concept), ("概念混淆", .concept), ("概念错误", .concept),
            ("method", .method), ("strategy", .method), ("method_error", .method), ("方法不会", .method), ("方法不当", .method), ("方法错误", .method),
            ("calculation", .calculation), ("computing", .calculation), ("calculation_error", .calculation), ("计算失误", .calculation), ("计算错误", .calculation), ("运算错误", .calculation),
            ("reading", .reading), ("misread", .reading), ("reading_error", .reading), ("审题遗漏", .reading), ("审题不清", .reading), ("审题错误", .reading),
            ("steps", .steps), ("procedure", .steps), ("incomplete_steps", .steps), ("步骤不完整", .steps), ("跳步", .steps), ("过程不完整", .steps),
            ("memory", .memory), ("recall", .memory), ("memory_error", .memory), ("记忆模糊", .memory), ("遗忘", .memory), ("记忆错误", .memory)
        ]
        for (raw, expected) in aliases {
            XCTAssertEqual(ErrorType.parse(raw), expected, raw)
        }
        XCTAssertNil(ErrorType.parse("unknown"))
        XCTAssertNil(ErrorType.parse(nil))
    }

    func testEnumParsingHelpersAndQuestionOrigin() {
        XCTAssertEqual(AnswerKind.parse("single_choice"), .singleChoice)
        XCTAssertEqual(AnswerKind.parse("choice"), .singleChoice)
        XCTAssertEqual(AnswerKind.parse("multiple-choice"), .singleChoice)
        XCTAssertEqual(AnswerKind.parse("选择题"), .singleChoice)
        XCTAssertEqual(AnswerKind.parse("numeric"), .numeric)
        XCTAssertEqual(AnswerKind.parse("number"), .numeric)
        XCTAssertEqual(AnswerKind.parse("calculation"), .numeric)
        XCTAssertEqual(AnswerKind.parse("数值"), .numeric)
        XCTAssertEqual(AnswerKind.parse("exact_text"), .exactText)
        XCTAssertEqual(AnswerKind.parse("fill-blank"), .exactText)
        XCTAssertEqual(AnswerKind.parse("填空"), .exactText)
        XCTAssertEqual(AnswerKind.parse("free_response"), .freeResponse)
        XCTAssertEqual(AnswerKind.parse("subjective"), .freeResponse)
        XCTAssertEqual(AnswerKind.parse("解答题"), .freeResponse)
        XCTAssertNil(AnswerKind.parse("essay"))
        XCTAssertNil(AnswerKind.parse(nil))

        XCTAssertEqual(Correctness.parse("correct"), .correct)
        XCTAssertEqual(Correctness.parse("right"), .correct)
        XCTAssertEqual(Correctness.parse("正确"), .correct)
        XCTAssertEqual(Correctness.parse("incorrect"), .incorrect)
        XCTAssertEqual(Correctness.parse("wrong"), .incorrect)
        XCTAssertEqual(Correctness.parse("错误"), .incorrect)
        XCTAssertEqual(Correctness.parse("needs-review"), .needsReview)
        XCTAssertEqual(Correctness.parse("uncertain"), .needsReview)
        XCTAssertEqual(Correctness.parse("待确认"), .needsReview)
        XCTAssertNil(Correctness.parse("maybe"))
        XCTAssertNil(Correctness.parse(nil))

        XCTAssertFalse(QuestionOrigin.curated.isAIGenerated)
        XCTAssertFalse(QuestionOrigin.curatedVariant.isAIGenerated)
        XCTAssertTrue(QuestionOrigin.aiPrepared.isAIGenerated)
        XCTAssertTrue(QuestionOrigin.aiGenerated.isAIGenerated)
        XCTAssertFalse(QuestionOrigin.localGuide.isAIGenerated)

        for source in [AttemptSource.tutor, .practice, .review, .variant, .homeworkCheck] {
            XCTAssertFalse(source.displayName.isEmpty)
        }
        XCTAssertEqual(AttemptSource.homeworkCheck.rawValue, "homework_check")
    }

    func testProfileSnapshotAndAttemptHelpers() {
        let defaultProfile = ProfileSnapshot()
        XCTAssertEqual(defaultProfile.displayName, "同学")
        XCTAssertEqual(defaultProfile.grade, 7)
        XCTAssertEqual(defaultProfile.dailyGoalMinutes, 15)
        XCTAssertEqual(defaultProfile.preferredSubjects, Subject.defaultSelection)

        let expectedGrades = ["一年级", "二年级", "三年级", "四年级", "五年级", "六年级", "七年级", "八年级", "九年级", "高一", "高二", "高三"]
        for grade in 1...12 {
            let profile = ProfileSnapshot(grade: grade)
            XCTAssertEqual(profile.gradeName, expectedGrades[grade - 1])
            XCTAssertEqual(profile.stageName, grade <= 6 ? "小学" : (grade <= 9 ? "初中" : "高中"))
        }
        XCTAssertEqual(ProfileSnapshot(grade: 0).stageName, "小学")
        XCTAssertEqual(ProfileSnapshot(grade: 0).gradeName, "一年级")
        XCTAssertEqual(ProfileSnapshot(grade: 13).gradeName, "高三")

        let attempt = Attempt(questionID: "q", subject: .math, isCorrect: false, skipped: true, usedHints: 2, errorType: .concept, durationSeconds: -10, timestamp: TestSupport.date(2026, 1, 1), source: .review, isReview: true)
        XCTAssertEqual(attempt.durationSeconds, 0)
        XCTAssertTrue(attempt.skipped)
        XCTAssertTrue(attempt.isReview)
        XCTAssertEqual(attempt.errorType, .concept)

        let state = Attempt(id: UUID(), questionID: "q", subject: .math, isCorrect: true, skipped: false, usedHints: 0, errorType: nil, durationSeconds: 30, timestamp: TestSupport.date(2026, 1, 1), source: .practice, isReview: false)
        XCTAssertEqual(state, state)
        XCTAssertEqual(MasteryStatus.learning.displayName, "待巩固")
        XCTAssertEqual(MasteryStatus.reviewing.displayName, "复习中")
        XCTAssertEqual(MasteryStatus.mastered.displayName, "已掌握")
    }

    func testQuestionDefaultsComputedPropertiesAndCodableRoundTrip() throws {
        let question = Question(
            id: "roundtrip",
            subject: .physics,
            grade: 8,
            difficulty: 3,
            knowledgePoints: ["速度"],
            stem: "题目",
            answer: "60",
            acceptedAnswers: ["60", "", "60", "六十"],
            answerKind: .numeric,
            hints: ["提示"],
            steps: [SolutionStep(title: "一步", detail: "细节")],
            commonMistakes: [CommonMistake(answer: "240", errorType: .concept, message: "乘除混淆")],
            likelyErrorTypes: [.concept],
            followUps: [FollowUp(question: "为什么？", answer: "因为")],
            rubric: [],
            estimatedMinutes: 0,
            origin: .curated,
            parentID: nil,
            sourceLabel: "来源"
        )
        XCTAssertEqual(question.acceptedAnswers, ["60", "六十"])
        XCTAssertEqual(question.estimatedMinutes, 1, "最少 1 分钟")
        XCTAssertEqual(question.difficultyLabel, "挑战")
        XCTAssertTrue(question.isCurated)
        XCTAssertFalse(question.isAIGenerated)
        XCTAssertFalse(question.isLocalGuide)
        XCTAssertFalse(question.needsSelfAssessment)
        XCTAssertEqual(question.rootID, "roundtrip")
        XCTAssertEqual(question.steps.first?.id, "一步|细节")
        XCTAssertEqual(question.followUps.first?.id, "为什么？")

        let encoded = try JSONEncoder().encode(question)
        let decoded = try JSONDecoder().decode(Question.self, from: encoded)
        XCTAssertEqual(decoded, question, "编码后再解码应保持题目完全一致")

        let minimalJSON = """
        {"id":"m","subject":"math","grade":7,"stem":"题","answer":"1","answer_kind":"numeric"}
        """
        let minimal = try JSONDecoder().decode(Question.self, from: Data(minimalJSON.utf8))
        XCTAssertEqual(minimal.difficulty, 2)
        XCTAssertEqual(minimal.difficultyLabel, "巩固")
        XCTAssertEqual(minimal.sourceLabel, "原创示例题")
        XCTAssertEqual(minimal.origin, .curated)
        XCTAssertEqual(minimal.acceptedAnswers, ["1"])
        XCTAssertEqual(minimal.estimatedMinutes, 3)
        XCTAssertTrue(minimal.knowledgePoints.isEmpty)
        XCTAssertTrue(minimal.commonMistakes.isEmpty)
        XCTAssertNil(minimal.parentID)
        XCTAssertEqual(minimal.rootID, "m")
        XCTAssertFalse(minimal.needsSelfAssessment)

        let variantJSON = """
        {"id":"v","subject":"math","grade":7,"stem":"变式","answer":"2","answer_kind":"numeric","origin":"curated_variant","parent_id":"m"}
        """
        let variant = try JSONDecoder().decode(Question.self, from: Data(variantJSON.utf8))
        XCTAssertEqual(variant.sourceLabel, "原创变式题")
        XCTAssertEqual(variant.rootID, "m")
        XCTAssertTrue(variant.isCurated)
        XCTAssertFalse(variant.isAIGenerated)

        let free = Question(id: "f", subject: .chinese, grade: 7, knowledgePoints: [], stem: "谈谈", answer: "", answerKind: .freeResponse, origin: .localGuide)
        XCTAssertTrue(free.isLocalGuide)
        XCTAssertTrue(free.needsSelfAssessment)

        let solution = SolutionStep(title: "A", detail: "B")
        XCTAssertEqual(solution.id, "A|B")
    }

    func testFreeResponseQuestionMetadata() {
        let question = Question(
            id: "free",
            subject: .chinese,
            grade: 7,
            knowledgePoints: ["表达"],
            stem: "谈谈你的看法",
            options: [QuestionOption(id: "A", text: "甲")],
            answer: "",
            answerKind: .freeResponse,
            origin: .localGuide
        )
        XCTAssertTrue(question.needsSelfAssessment)
        XCTAssertTrue(question.isLocalGuide)
        XCTAssertEqual(question.acceptedAnswers, [])
        XCTAssertEqual(question.answerKind, .freeResponse)
    }
}

// MARK: - URLSessionTransport tests

private final class URLProtocolStub: URLProtocol {
    static var handler: ((URLRequest) throws -> (URLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = URLProtocolStub.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.unknown))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

final class URLSessionTransportTests: XCTestCase {
    private func makeTransport() -> URLSessionTransport {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSessionTransport(session: URLSession(configuration: configuration))
    }

    func testTransportReturnsDataAndHTTPResponse() async throws {
        URLProtocolStub.handler = { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 201, httpVersion: nil, headerFields: ["X-Test": "1"])!
            return (response, Data("ok".utf8))
        }
        var request = URLRequest(url: URL(string: "https://example.com/chat/completions")!)
        request.httpMethod = "POST"
        let (data, response) = try await makeTransport().send(request)
        XCTAssertEqual(response.statusCode, 201)
        XCTAssertEqual(String(data: data, encoding: .utf8), "ok")
        URLProtocolStub.handler = nil
    }

    func testTransportRejectsNonHTTPResponse() async {
        URLProtocolStub.handler = { request in
            (URLResponse(url: request.url!, mimeType: nil, expectedContentLength: 0, textEncodingName: nil), Data())
        }
        let request = URLRequest(url: URL(string: "https://example.com")!)
        do {
            _ = try await makeTransport().send(request)
            XCTFail("Expected badServerResponse")
        } catch let error as URLError {
            XCTAssertEqual(error.code, .badServerResponse)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
        URLProtocolStub.handler = nil
    }

    func testTransportPropagatesNetworkFailure() async {
        URLProtocolStub.handler = { _ in throw URLError(.timedOut) }
        let request = URLRequest(url: URL(string: "https://example.com")!)
        do {
            _ = try await makeTransport().send(request)
            XCTFail("Expected timeout")
        } catch let error as URLError {
            XCTAssertEqual(error.code, .timedOut)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
        URLProtocolStub.handler = nil
    }
}
