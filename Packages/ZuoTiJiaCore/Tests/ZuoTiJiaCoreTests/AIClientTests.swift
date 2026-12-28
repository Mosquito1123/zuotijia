import XCTest
@testable import ZuoTiJiaCore

private actor StubServer {
    struct Reply {
        let status: Int
        let body: String
    }

    private var replies: [Reply]
    private(set) var requests: [URLRequest] = []
    private let error: Error?

    init(_ replies: [Reply] = [], error: Error? = nil) {
        self.replies = replies
        self.error = error
    }

    func handle(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        requests.append(request)
        if let error { throw error }
        let reply = replies.isEmpty ? Reply(status: 500, body: "{\"error\":{\"message\":\"stub exhausted\"}}") : replies.removeFirst()
        let response = HTTPURLResponse(
            url: request.url ?? URL(string: "https://example.com")!,
            statusCode: reply.status,
            httpVersion: nil,
            headerFields: ["Content-Type": "application/json"]
        )!
        return (Data(reply.body.utf8), response)
    }
}

private func completionReply(_ content: String, status: Int = 200) -> StubServer.Reply {
    let payload: [String: Any] = [
        "id": "chatcmpl-test",
        "choices": [
            ["index": 0, "message": ["role": "assistant", "content": content], "finish_reason": "stop"]
        ]
    ]
    let data = try! JSONSerialization.data(withJSONObject: payload)
    return StubServer.Reply(status: status, body: String(data: data, encoding: .utf8)!)
}

private func errorReply(status: Int, message: String = "something went wrong") -> StubServer.Reply {
    StubServer.Reply(status: status, body: "{\"error\":{\"message\":\"\(message)\"}}")
}

private func makeClient(_ server: StubServer, configuration: AIConfiguration = .deepSeek(apiKey: "sk-test")) -> OpenAICompatibleClient {
    OpenAICompatibleClient(
        configuration: configuration,
        transport: URLProtocolStubTransport { request in
            try await server.handle(request)
        }
    )
}

private let prepareJSON = """
{
  "reference_answer": "5/6",
  "accepted_answers": ["六分之五", "5/6"],
  "answer_kind": "numeric",
  "knowledge_points": ["异分母分数加法"],
  "hints": ["先通分", "化成同分母", "分子相加"],
  "steps": [{"title": "通分", "detail": "1/2=3/6，1/3=2/6"}, {"title": "相加", "detail": "3/6+2/6=5/6"}],
  "follow_ups": ["为什么要通分？", "怎么找公分母？"],
  "likely_error_types": ["concept", "calculation"],
  "rubric": [],
  "feedback": "先通分再相加。",
  "confidence": 0.93
}
"""

final class AIClientTests: XCTestCase {
    func testChatCompletionsURLBuilder() {
        XCTAssertEqual(
            OpenAICompatibleClient.chatCompletionsURL(for: URL(string: "https://api.deepseek.com")!).absoluteString,
            "https://api.deepseek.com/chat/completions"
        )
        XCTAssertEqual(
            OpenAICompatibleClient.chatCompletionsURL(for: URL(string: "https://api.deepseek.com/v1")!).absoluteString,
            "https://api.deepseek.com/v1/chat/completions"
        )
        XCTAssertEqual(
            OpenAICompatibleClient.chatCompletionsURL(for: URL(string: "https://proxy.example.com/v1/chat/completions")!).absoluteString,
            "https://proxy.example.com/v1/chat/completions"
        )
    }

    func testConfigurationUsabilityRules() {
        XCTAssertTrue(AIConfiguration.deepSeek(apiKey: "sk-x").isUsable)
        XCTAssertFalse(AIConfiguration.deepSeek(apiKey: "  ").isUsable)
        let customHTTPS = AIConfiguration(provider: .custom, baseURL: URL(string: "https://proxy.example.com/v1")!, model: "tutor", apiKey: "")
        XCTAssertTrue(customHTTPS.isUsable, "自定义代理可以把鉴权放在代理侧")
        XCTAssertEqual(customHTTPS.teacherName, "AI 老师")
        let localHTTP = AIConfiguration(provider: .custom, baseURL: URL(string: "http://localhost:8787/v1")!, model: "tutor", apiKey: "")
        XCTAssertTrue(localHTTP.isUsable)
        XCTAssertTrue(localHTTP.isLocalHost)
        let remoteHTTP = AIConfiguration(provider: .custom, baseURL: URL(string: "http://example.com")!, model: "tutor", apiKey: "")
        XCTAssertFalse(remoteHTTP.isUsable)
        let emptyModel = AIConfiguration(provider: .custom, baseURL: URL(string: "https://proxy.example.com")!, model: " ", apiKey: "")
        XCTAssertFalse(emptyModel.isUsable)
        XCTAssertEqual(AIConfiguration.deepSeek(apiKey: "k").teacherName, "DeepSeek 老师")
    }

    func testPrepareSendsOpenAICompatibleRequestAndParsesFencedJSON() async throws {
        let server = StubServer([completionReply("好的，结果如下：\n```json\n\(prepareJSON)\n```")])
        let client = makeClient(server)
        let prepared = try await client.prepare(TutorPrepareInput(questionText: "计算 1/2 + 1/3 = ？", subject: .math, grade: 5))

        XCTAssertEqual(prepared.referenceAnswer, "5/6")
        XCTAssertEqual(prepared.answerKind, .numeric)
        XCTAssertEqual(prepared.acceptedAnswers, ["5/6", "六分之五"])
        XCTAssertEqual(prepared.knowledgePoints, ["异分母分数加法"])
        XCTAssertEqual(prepared.hints, ["先通分", "化成同分母", "分子相加"])
        XCTAssertEqual(prepared.steps.count, 2)
        XCTAssertEqual(prepared.followUps, ["为什么要通分？", "怎么找公分母？"])
        XCTAssertEqual(prepared.likelyErrorTypes, [.concept, .calculation])
        XCTAssertEqual(prepared.confidence, 0.93, accuracy: 1e-9)
        XCTAssertEqual(prepared.feedback, "先通分再相加。")

        let requests = await server.requests
        XCTAssertEqual(requests.count, 1)
        let request = try XCTUnwrap(requests.first)
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.url?.absoluteString, "https://api.deepseek.com/chat/completions")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer sk-test")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")

        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody)) as? [String: Any])
        XCTAssertEqual(body["model"] as? String, "deepseek-chat")
        XCTAssertEqual(body["stream"] as? Bool, false)
        XCTAssertEqual((body["response_format"] as? [String: Any])?["type"] as? String, "json_object")
        XCTAssertEqual(body["max_tokens"] as? Int, 1600)
        let messages = try XCTUnwrap(body["messages"] as? [[String: Any]])
        XCTAssertEqual(messages.count, 2)
        XCTAssertEqual(messages[0]["role"] as? String, "system")
        XCTAssertTrue((messages[0]["content"] as? String ?? "").contains("JSON"))
        XCTAssertTrue((messages[0]["content"] as? String ?? "").contains("5年级"))
        XCTAssertEqual(messages[1]["role"] as? String, "user")
        XCTAssertTrue((messages[1]["content"] as? String ?? "").contains("计算 1/2 + 1/3 = ？"))
        XCTAssertTrue((messages[1]["content"] as? String ?? "").contains("数学"))
    }

    func testPrepareInfersKindsAndGuardsMalformedPayloads() async throws {
        let numericServer = StubServer([completionReply("{\"reference_answer\":\"x=5/6\"}")])
        let numeric = try await makeClient(numericServer).prepare(TutorPrepareInput(questionText: "题", subject: .math, grade: 5))
        XCTAssertEqual(numeric.answerKind, .numeric)
        XCTAssertEqual(numeric.acceptedAnswers, ["x=5/6"])
        XCTAssertTrue(numeric.hints.isEmpty, "缺省提示由 makeQuestion 兜底，不在 DTO 层伪造")

        let choiceServer = StubServer([completionReply("{\"reference_answer\":\"B\",\"answer_kind\":\"single_choice\"}")])
        let choice = try await makeClient(choiceServer).prepare(TutorPrepareInput(questionText: "选择题", subject: .english, grade: 6))
        XCTAssertEqual(choice.answerKind, .exactText, "选择题缺少选项时退化为文本比对，避免出现空选项界面")
        XCTAssertTrue(choice.options.isEmpty)

        let emptyServer = StubServer([completionReply("{\"accepted_answers\":[\"6\"]}")])
        await XCTAssertThrowsErrorAsync(try await makeClient(emptyServer).prepare(TutorPrepareInput(questionText: "题", subject: .math, grade: 7))) { error in
            XCTAssertEqual(error as? TutorAIError, .malformedResponse)
        }

        let brokenServer = StubServer([completionReply("这不是 JSON")])
        await XCTAssertThrowsErrorAsync(try await makeClient(brokenServer).prepare(TutorPrepareInput(questionText: "题", subject: .math, grade: 7))) { error in
            XCTAssertEqual(error as? TutorAIError, .malformedResponse)
        }
    }

    func testEvaluateParsesVerdictAndClampsConfidence() async throws {
        let evalJSON = """
        {"correctness":"incorrect","error_type":"计算失误","error_explanation":"通分后分子相加出错。","feedback":"思路对了，再检查加法。","confidence":1.5,"knowledge_points":["分数加法"]}
        """
        let server = StubServer([completionReply(evalJSON)])
        let input = TutorEvaluateInput(question: SeedLibrary.bundled.question(id: "math-fraction-add")!, studentAnswer: "2/5", grade: 5)
        let evaluation = try await makeClient(server).evaluate(input)
        XCTAssertEqual(evaluation.correctness, .incorrect)
        XCTAssertEqual(evaluation.errorType, .calculation)
        XCTAssertEqual(evaluation.errorExplanation, "通分后分子相加出错。")
        XCTAssertEqual(evaluation.feedback, "思路对了，再检查加法。")
        XCTAssertEqual(evaluation.confidence, 1.0)
        XCTAssertEqual(evaluation.knowledgePoints, ["分数加法"])

        let evalRequests = await server.requests
        let evalRequest = try XCTUnwrap(evalRequests.first)
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(evalRequest.httpBody)) as? [String: Any])
        let messages = try XCTUnwrap(body["messages"] as? [[String: Any]])
        XCTAssertTrue((messages[1]["content"] as? String ?? "").contains("<student_answer>"))
        XCTAssertTrue((messages[1]["content"] as? String ?? "").contains("2/5"))
        XCTAssertTrue((messages[0]["content"] as? String ?? "").contains("needs_review"))

        let reviewServer = StubServer([completionReply("{\"correctness\":\"needs_review\",\"error_type\":\"concept\",\"confidence\":0.4,\"feedback\":\"步骤不够完整\"}")])
        let review = try await makeClient(reviewServer).evaluate(input)
        XCTAssertEqual(review.correctness, .needsReview)
        XCTAssertNil(review.errorType, "非错误判定不应携带错因")
        XCTAssertEqual(review.feedback, "步骤不够完整")
        XCTAssertTrue(review.knowledgePoints.isEmpty)

        let invalidServer = StubServer([completionReply("{\"correctness\":\"maybe\"}")])
        await XCTAssertThrowsErrorAsync(try await makeClient(invalidServer).evaluate(input)) { error in
            XCTAssertEqual(error as? TutorAIError, .malformedResponse)
        }
    }

    func testGenerateVariantsBuildsAIQuestionsAndSkipsInvalidOnes() async throws {
        let variantsJSON = """
        {"variants":[
          {"stem":"计算：1/4 + 1/5 = ？","answer":"9/20","accepted_answers":["9/20","二十分之九"],"answer_kind":"numeric","hints":["通分","化成分母 20","分子相加"],"steps":[{"title":"通分","detail":"1/4=5/20，1/5=4/20"},{"title":"相加","detail":"5/20+4/20=9/20"}],"knowledge_points":["异分母分数加法"],"likely_error_types":["concept"],"estimated_minutes":3},
          {"stem":"计算：1/5 + 1/6 = ？","answer":"","answer_kind":"numeric"},
          {"stem":"计算：2/3 + 1/6 = ？","answer":"5/6","answer_kind":"numeric","options":[],"hints":["通分"],"steps":[{"title":"通分","detail":"2/3=4/6"},{"title":"相加","detail":"4/6+1/6=5/6"}]},
          {"stem":"计算：1/2 + 1/4 = ？","answer":"3/4","answer_kind":"numeric"}
        ]}
        """
        let server = StubServer([completionReply("```json\n\(variantsJSON)\n```")])
        let base = try XCTUnwrap(SeedLibrary.bundled.question(id: "math-fraction-add-v1"))
        let input = VariantInput(question: base, referenceAnswer: "7/12", count: 2, grade: 5)
        let variants = try await makeClient(server).generateVariants(input)

        XCTAssertEqual(variants.count, 2, "按请求数量截断，并跳过缺答案的坏题")
        for variant in variants {
            XCTAssertTrue(variant.id.hasPrefix("ai-"))
            XCTAssertEqual(variant.origin, .aiGenerated)
            XCTAssertEqual(variant.parentID, "math-fraction-add", "新题应挂在母题根节点下，而不是变式的变式")
            XCTAssertEqual(variant.rootID, "math-fraction-add")
            XCTAssertEqual(variant.subject, .math)
            XCTAssertEqual(variant.grade, 5)
            XCTAssertEqual(variant.answerKind, .numeric)
            XCTAssertEqual(variant.sourceLabel, "AI 同类题")
            XCTAssertTrue(variant.isAIGenerated)
            XCTAssertFalse(variant.isCurated)
        }
        XCTAssertEqual(variants[0].answer, "9/20")
        XCTAssertEqual(variants[0].estimatedMinutes, 3)
        XCTAssertEqual(variants[0].hints.count, 3)
        XCTAssertEqual(variants[1].answer, "5/6")
        XCTAssertEqual(variants[1].knowledgePoints, ["异分母分数加法"], "缺失知识点时沿用原题")
        XCTAssertEqual(DeterministicGrader.grade(question: variants[0], response: "9/20").correctness, .correct)

        let variantRequests = await server.requests
        let variantRequest = try XCTUnwrap(variantRequests.first)
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(variantRequest.httpBody)) as? [String: Any])
        let messages = try XCTUnwrap(body["messages"] as? [[String: Any]])
        XCTAssertTrue((messages[1]["content"] as? String ?? "").contains("请生成 2 道同类变式题"))

        let badServer = StubServer([completionReply("{\"variants\":[{\"stem\":\"\",\"answer\":\"1\"}]}")])
        await XCTAssertThrowsErrorAsync(try await makeClient(badServer).generateVariants(input)) { error in
            XCTAssertEqual(error as? TutorAIError, .malformedResponse)
        }
    }

    func testChatSendsContextHistoryAndReturnsTrimmedText() async throws {
        let server = StubServer([completionReply("  先别急，我们一起看第一步：为什么要通分？  ")])
        let question = SeedLibrary.bundled.question(id: "math-fraction-add")!
        let history = [
            AIMessage(role: .user, content: "我还是不懂为什么要通分"),
            AIMessage(role: .assistant, content: "你觉得 1/2 和 1/3 的分数单位一样吗？"),
            AIMessage(role: .user, content: "不一样")
        ]
        let reply = try await makeClient(server).chat(TutorChatInput(question: question, referenceAnswer: "5/6", grade: 5, history: history))
        XCTAssertEqual(reply, "先别急，我们一起看第一步：为什么要通分？")

        let capturedRequests = await server.requests
        let request = try XCTUnwrap(capturedRequests.first)
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody)) as? [String: Any])
        XCTAssertNil(body["response_format"])
        XCTAssertEqual(body["temperature"] as? Double, 0.6)
        let messages = try XCTUnwrap(body["messages"] as? [[String: Any]])
        XCTAssertEqual(messages.count, 4)
        XCTAssertEqual(messages[0]["role"] as? String, "system")
        let system = try XCTUnwrap(messages[0]["content"] as? String)
        XCTAssertTrue(system.contains("苏格拉底"))
        XCTAssertTrue(system.contains("1/2 + 1/3"))
        XCTAssertTrue(system.contains("5/6"))
        XCTAssertTrue(system.contains("5年级"))
        XCTAssertEqual(messages[1]["content"] as? String, "我还是不懂为什么要通分")
        XCTAssertEqual(messages[3]["content"] as? String, "不一样")

        let blankServer = StubServer([completionReply("   ")])
        await XCTAssertThrowsErrorAsync(try await makeClient(blankServer).chat(TutorChatInput(question: nil, referenceAnswer: nil, grade: 7, history: history))) { error in
            XCTAssertEqual(error as? TutorAIError, .emptyResponse)
        }
    }

    func testTestConnectionReturnsText() async throws {
        let server = StubServer([completionReply("连接成功")])
        let text = try await makeClient(server).testConnection()
        XCTAssertEqual(text, "连接成功")
        let testRequests = await server.requests
        let testRequest = try XCTUnwrap(testRequests.first)
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(testRequest.httpBody)) as? [String: Any])
        XCTAssertEqual(body["max_tokens"] as? Int, 32)
        XCTAssertEqual(body["temperature"] as? Int, 0)
    }

    func testHTTPStatusMapping() async throws {
        let input = TutorPrepareInput(questionText: "题", subject: .math, grade: 7)

        let unauthorized = StubServer([errorReply(status: 401, message: "Invalid API key")])
        await expectAIError(.invalidAPIKey) { _ = try await makeClient(unauthorized).prepare(input) }

        let forbidden = StubServer([errorReply(status: 403, message: "Forbidden")])
        await expectAIError(.invalidAPIKey) { _ = try await makeClient(forbidden).prepare(input) }

        let balance = StubServer([errorReply(status: 402, message: "Insufficient Balance")])
        await expectAIError(.insufficientBalance) { _ = try await makeClient(balance).prepare(input) }

        let limited = StubServer([errorReply(status: 429, message: "Rate limit")])
        await expectAIError(.rateLimited) { _ = try await makeClient(limited).prepare(input) }

        let busy = StubServer([errorReply(status: 503, message: "overloaded")])
        await expectAIError(.serverBusy(503)) { _ = try await makeClient(busy).prepare(input) }

        let badRequest = StubServer([errorReply(status: 400, message: "model not found"), errorReply(status: 400, message: "model not found")])
        await expectAIError(.badRequest("model not found")) { _ = try await makeClient(badRequest).prepare(input) }
        let badRequestCount = await badRequest.requests.count
        XCTAssertEqual(badRequestCount, 2, "JSON 模式被拒绝时会去掉 response_format 重试一次")
    }

    func testJSONModeRetriesWithoutResponseFormatOnBadRequest() async throws {
        let server = StubServer([errorReply(status: 400, message: "response_format unsupported"), completionReply(prepareJSON)])
        let prepared = try await makeClient(server).prepare(TutorPrepareInput(questionText: "题", subject: .math, grade: 5))
        XCTAssertEqual(prepared.referenceAnswer, "5/6")
        let requests = await server.requests
        XCTAssertEqual(requests.count, 2)
        let first = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(requests[0].httpBody)) as? [String: Any])
        let second = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(requests[1].httpBody)) as? [String: Any])
        XCTAssertNotNil(first["response_format"])
        XCTAssertNil(second["response_format"])
    }

    func testNetworkAndCancellationErrors() async throws {
        let offline = StubServer(error: URLError(.notConnectedToInternet))
        do {
            _ = try await makeClient(offline).testConnection()
            XCTFail("Expected network error")
        } catch let error as TutorAIError {
            guard case .network = error else {
                XCTFail("Expected .network, got \(error)")
                return
            }
            XCTAssertFalse(error.errorDescription?.isEmpty ?? true)
        }

        let cancelled = StubServer(error: URLError(.cancelled))
        await expectAIError(.cancelled) { _ = try await makeClient(cancelled).testConnection() }

        let odd = StubServer(error: NSError(domain: "test", code: 1))
        do {
            _ = try await makeClient(odd).testConnection()
            XCTFail("Expected network error")
        } catch let error as TutorAIError {
            guard case .network = error else {
                XCTFail("Expected .network, got \(error)")
                return
            }
        }
    }

    func testCustomProxyCanOmitKeyAndUsesConfiguredPath() async throws {
        let server = StubServer([completionReply(prepareJSON)])
        let config = AIConfiguration(provider: .custom, baseURL: URL(string: "https://proxy.example.com/v1")!, model: "tutor-mini", apiKey: "")
        _ = try await makeClient(server, configuration: config).prepare(TutorPrepareInput(questionText: "题", subject: .math, grade: 5))
        let proxyRequests = await server.requests
        let request = try XCTUnwrap(proxyRequests.first)
        XCTAssertEqual(request.url?.absoluteString, "https://proxy.example.com/v1/chat/completions")
        XCTAssertNil(request.value(forHTTPHeaderField: "Authorization"))
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody)) as? [String: Any])
        XCTAssertEqual(body["model"] as? String, "tutor-mini")
    }

    func testValidationRejectsInsecureOrIncompleteConfigurations() async throws {
        let input = TutorPrepareInput(questionText: "题", subject: .math, grade: 7)
        let insecure = AIConfiguration(provider: .custom, baseURL: URL(string: "http://example.com/v1")!, model: "m", apiKey: "")
        await expectAIError(.invalidBaseURL) { _ = try await makeClient(StubServer([completionReply(prepareJSON)]), configuration: insecure).prepare(input) }

        let missingKey = AIConfiguration.deepSeek(apiKey: " ")
        await expectAIError(.notConfigured) { _ = try await makeClient(StubServer([completionReply(prepareJSON)]), configuration: missingKey).prepare(input) }

        let missingModel = AIConfiguration(provider: .custom, baseURL: URL(string: "https://proxy.example.com")!, model: " ", apiKey: "")
        await expectAIError(.notConfigured) { _ = try await makeClient(StubServer([completionReply(prepareJSON)]), configuration: missingModel).prepare(input) }

        let local = AIConfiguration(provider: .custom, baseURL: URL(string: "http://localhost:8787/v1")!, model: "m", apiKey: "")
        let localServer = StubServer([completionReply(prepareJSON)])
        _ = try await makeClient(localServer, configuration: local).prepare(input)
        let localRequests = await localServer.requests
        XCTAssertEqual(localRequests.first?.url?.absoluteString, "http://localhost:8787/v1/chat/completions")
    }

    func testErrorLocalizationIsHelpfulAndNonEmpty() {
        let errors: [TutorAIError] = [
            .notConfigured, .invalidBaseURL, .invalidAPIKey, .insufficientBalance, .rateLimited,
            .serverBusy(500), .badRequest("bad"), .network("offline"), .malformedResponse, .emptyResponse, .cancelled
        ]
        for error in errors {
            XCTAssertFalse(error.errorDescription?.isEmpty ?? true)
            XCTAssertFalse(error.errorDescription?.contains("sk-") ?? false)
        }
    }

    // MARK: - Helpers

    private func expectAIError<T>(
        _ expected: TutorAIError,
        file: StaticString = #filePath,
        line: UInt = #line,
        _ operation: () async throws -> T
    ) async {
        do {
            _ = try await operation()
            XCTFail("Expected \(expected)", file: file, line: line)
        } catch {
            XCTAssertEqual(error as? TutorAIError, expected, file: file, line: line)
        }
    }
}

private func XCTAssertThrowsErrorAsync<T>(
    _ expression: @autoclosure () async throws -> T,
    _ handler: (Error) -> Void = { _ in },
    file: StaticString = #filePath,
    line: UInt = #line
) async {
    do {
        _ = try await expression()
        XCTFail("Expected error to be thrown", file: file, line: line)
    } catch {
        handler(error)
    }
}

final class AIJSONExtractorTests: XCTestCase {
    func testStripsFencesAndExtractsObjects() {
        XCTAssertEqual(AIJSONExtractor.stripFences("```json\n{\"a\":1}\n```"), "{\"a\":1}")
        XCTAssertEqual(AIJSONExtractor.stripFences("```\n[1,2]\n```"), "[1,2]")
        XCTAssertEqual(AIJSONExtractor.stripFences("  plain  "), "plain")
        let data = AIJSONExtractor.extractJSONObject(from: "说明文字\n```json\n{\"a\":{\"b\":2}}\n```\n结尾")
        XCTAssertEqual(String(data: data ?? Data(), encoding: .utf8), "{\"a\":{\"b\":2}}")
        XCTAssertNil(AIJSONExtractor.extractJSONObject(from: "没有对象"))
        XCTAssertEqual(String(data: AIJSONExtractor.extractJSONObject(from: "{}") ?? Data(), encoding: .utf8), "{}")
        XCTAssertNil(AIJSONExtractor.extractJSONArray(from: "无数组"))
        XCTAssertEqual(String(data: AIJSONExtractor.extractJSONArray(from: "结果：[{\"a\":1}] 完") ?? Data(), encoding: .utf8), "[{\"a\":1}]")
    }

    func testPreparedQuestionMappingFillsDefaultsAndPreservesReferenceAnswer() {
        let prepared = PreparedTutorQuestion(
            referenceAnswer: " 5/6 ",
            acceptedAnswers: ["5/6", "六分之五", "  "],
            options: [],
            answerKind: .singleChoice,
            knowledgePoints: [],
            hints: [],
            steps: [],
            followUps: [" 为什么？ ", ""],
            likelyErrorTypes: [],
            rubric: [],
            feedback: "",
            confidence: 0.8
        )
        let question = prepared.makeQuestion(stem: "计算 1/2+1/3", subject: .math, grade: 5)
        XCTAssertTrue(question.id.hasPrefix("ai-"))
        XCTAssertEqual(question.origin, .aiPrepared)
        XCTAssertTrue(question.isAIGenerated)
        XCTAssertEqual(question.answer, "5/6")
        XCTAssertEqual(question.answerKind, .exactText, "无选项的选择题退化为文本比对")
        XCTAssertEqual(question.acceptedAnswers, ["5/6", "六分之五"])
        XCTAssertEqual(question.hints, LocalGuideBuilder.genericHints)
        XCTAssertEqual(question.steps.count, 1)
        XCTAssertEqual(question.knowledgePoints, ["综合应用"])
        XCTAssertEqual(question.followUps.map(\.question), ["为什么？"])
        XCTAssertEqual(question.likelyErrorTypes, [.concept, .method, .calculation, .reading, .steps])
        XCTAssertEqual(question.sourceLabel, "AI 老师解析")

        let empty = PreparedTutorQuestion(referenceAnswer: "   ", answerKind: .numeric)
        let free = empty.makeQuestion(stem: "谈谈你的理解", subject: .chinese, grade: 8)
        XCTAssertEqual(free.answerKind, .freeResponse, "没有参考答案时绝不伪造答案")
        XCTAssertTrue(free.answer.isEmpty)
        XCTAssertTrue(free.needsSelfAssessment)

        let choiceOptions = [QuestionOption(id: "A", text: "go"), QuestionOption(id: "B", text: "goes")]
        let choice = PreparedTutorQuestion(referenceAnswer: "B", options: choiceOptions, answerKind: .singleChoice)
            .makeQuestion(stem: "She ___ to school.", subject: .english, grade: 6)
        XCTAssertEqual(choice.answerKind, .singleChoice)
        XCTAssertEqual(choice.options, choiceOptions)
        XCTAssertEqual(DeterministicGrader.grade(question: choice, response: "b").correctness, .correct)
    }

    // MARK: - Independent verification (agent second pass)

    func testVerifyParsesVerifiedReviseAndClarification() async throws {
        let base = try XCTUnwrap(SeedLibrary.bundled.question(id: "math-fraction-add"))
        let input = TutorVerifyInput(question: base, grade: 5, originalText: "计算 1/2 + 1/3")

        let verifiedJSON = """
        {"verdict":"verified","corrected_answer":"","corrected_steps":[],"issues":[],"clarification_question":"","confidence":0.97,"summary":"已独立验算，答案与步骤一致。"}
        """
        let verifiedServer = StubServer([completionReply(verifiedJSON)])
        let verified = try await makeClient(verifiedServer).verify(input)
        XCTAssertEqual(verified.verdict, .verified)
        XCTAssertEqual(verified.confidence, 0.97)
        XCTAssertEqual(verified.summary, "已独立验算，答案与步骤一致。")
        XCTAssertTrue(verified.correctedAnswer.isEmpty)
        XCTAssertEqual(base.applying(verified).answer, base.answer, "verified 不应修改原题")

        let requests = await verifiedServer.requests
        let request = try XCTUnwrap(requests.first)
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody)) as? [String: Any])
        let messages = try XCTUnwrap(body["messages"] as? [[String: Any]])
        XCTAssertTrue((messages[0]["content"] as? String ?? "").contains("独立复核老师"))
        XCTAssertTrue((messages[0]["content"] as? String ?? "").contains("needs_clarification"))
        let userPrompt = messages[1]["content"] as? String ?? ""
        XCTAssertTrue(userPrompt.contains("<ocr_text>"))
        XCTAssertTrue(userPrompt.contains("计算 1/2 + 1/3"))
        XCTAssertTrue(userPrompt.contains("候选答案：5/6"))
        XCTAssertEqual((body["response_format"] as? [String: Any])?["type"] as? String, "json_object")

        let reviseJSON = """
        {"verdict":"revise","corrected_answer":"3/4","corrected_steps":[{"title":"重新通分","detail":"1/2 + 1/3 应为 5/6，经复核原题题干为 1/2 + 1/4 = 3/4。"}],"issues":["题干 OCR 可能有误"],"clarification_question":"","confidence":0.88,"summary":"题干识别可能有偏差，已按原图信息修正。"}
        """
        let reviseServer = StubServer([completionReply(reviseJSON)])
        let revise = try await makeClient(reviseServer).verify(input)
        XCTAssertEqual(revise.verdict, .revise)
        XCTAssertEqual(revise.correctedAnswer, "3/4")
        XCTAssertEqual(revise.correctedSteps.count, 1)
        XCTAssertEqual(revise.issues, ["题干 OCR 可能有误"])
        let revised = base.applying(revise)
        XCTAssertEqual(revised.answer, "3/4")
        XCTAssertTrue(revised.acceptedAnswers.contains("3/4"))
        XCTAssertEqual(revised.steps.map(\.title), ["重新通分"])
        XCTAssertEqual(revised.id, base.id, "修正答案不应改变题目 ID")

        let clarifyJSON = """
        {"verdict":"needs_clarification","corrected_answer":"不应生效","corrected_steps":[{"title":"不应生效","detail":"x"}],"issues":["题目被截断"],"clarification_question":"请补拍题目的下半部分。","confidence":0.4,"summary":"条件不完整。"}
        """
        let clarifyServer = StubServer([completionReply(clarifyJSON)])
        let clarify = try await makeClient(clarifyServer).verify(input)
        XCTAssertEqual(clarify.verdict, .needsClarification)
        XCTAssertEqual(clarify.clarificationQuestion, "请补拍题目的下半部分。")
        XCTAssertTrue(clarify.correctedAnswer.isEmpty, "需要澄清时应丢弃候选修正")
        XCTAssertTrue(clarify.correctedSteps.isEmpty)
        XCTAssertEqual(base.applying(clarify).answer, base.answer)

        let invalidServer = StubServer([completionReply("{\"verdict\":\"unknown\"}")])
        await XCTAssertThrowsErrorAsync(try await makeClient(invalidServer).verify(input)) { error in
            XCTAssertEqual(error as? TutorAIError, .malformedResponse)
        }
    }
}
