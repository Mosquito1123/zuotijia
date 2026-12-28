import Foundation

/// 兼容 DeepSeek 与任意 OpenAI Chat Completions 协议的客户端。
/// 不记录、不打印 API Key；远端返回的结构化答案会被严格校验后再交给学习流程。
public struct OpenAICompatibleClient: TutorAIProviding {
    public let configuration: AIConfiguration
    private let transport: any HTTPTransport

    public init(configuration: AIConfiguration, transport: any HTTPTransport = URLSessionTransport()) {
        self.configuration = configuration
        self.transport = transport
    }

    public static func chatCompletionsURL(for baseURL: URL) -> URL {
        let path = baseURL.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if path.hasSuffix("chat/completions") {
            return baseURL
        }
        return baseURL.appendingPathComponent("chat/completions")
    }

    // MARK: - TutorAIProviding

    public func testConnection() async throws -> String {
        let content = try await sendChat(
            messages: PromptBuilder.testConnectionMessages(),
            jsonMode: false,
            temperature: 0,
            maxTokens: 32
        )
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func prepare(_ input: TutorPrepareInput) async throws -> PreparedTutorQuestion {
        let messages = [
            WireMessage(role: "system", content: PromptBuilder.prepareSystem(grade: input.grade)),
            WireMessage(role: "user", content: PromptBuilder.prepareUser(input))
        ]
        let content = try await sendChat(messages: messages, jsonMode: true, temperature: 0.2, maxTokens: 1600)
        guard let data = AIJSONExtractor.extractJSONObject(from: content) else {
            throw TutorAIError.malformedResponse
        }
        let dto: PrepareDTO
        do {
            dto = try Self.makeDecoder().decode(PrepareDTO.self, from: data)
        } catch {
            throw TutorAIError.malformedResponse
        }
        guard let rawAnswer = dto.referenceAnswer?.trimmingCharacters(in: .whitespacesAndNewlines), !rawAnswer.isEmpty else {
            throw TutorAIError.malformedResponse
        }
        let options = (dto.options ?? []).filter { !$0.id.trimmingCharacters(in: .whitespaces).isEmpty && !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }
        var kind = AnswerKind.parse(dto.answerKind) ?? Self.inferAnswerKind(answer: rawAnswer, options: options)
        if kind == .singleChoice && options.isEmpty {
            kind = .exactText
        }
        var accepted: [String] = []
        for value in [rawAnswer] + (dto.acceptedAnswers ?? []) {
            let cleaned = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if !cleaned.isEmpty && !accepted.contains(cleaned) {
                accepted.append(cleaned)
            }
        }
        let hints = (dto.hints ?? []).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let steps = (dto.steps ?? []).filter { !$0.title.trimmingCharacters(in: .whitespaces).isEmpty || !$0.detail.trimmingCharacters(in: .whitespaces).isEmpty }
        let errorTypes = Self.parseErrorTypes(dto.likelyErrorTypes)
        let followUps = (dto.followUps ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let feedback = dto.feedback?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let knowledgePoints = (dto.knowledgePoints ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return PreparedTutorQuestion(
            referenceAnswer: rawAnswer,
            acceptedAnswers: accepted,
            options: kind == .singleChoice ? options : [],
            answerKind: kind,
            knowledgePoints: knowledgePoints,
            hints: Array(hints.prefix(3)),
            steps: Array(steps.prefix(5)),
            followUps: Array(followUps.prefix(4)),
            likelyErrorTypes: errorTypes,
            rubric: (dto.rubric ?? []).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty },
            feedback: feedback,
            confidence: Self.clamp(dto.confidence ?? 0.6)
        )
    }

    public func evaluate(_ input: TutorEvaluateInput) async throws -> AIEvaluation {
        let messages = [
            WireMessage(role: "system", content: PromptBuilder.evaluateSystem(grade: input.grade)),
            WireMessage(role: "user", content: PromptBuilder.evaluateUser(input))
        ]
        let content = try await sendChat(messages: messages, jsonMode: true, temperature: 0.1, maxTokens: 700)
        guard let data = AIJSONExtractor.extractJSONObject(from: content) else {
            throw TutorAIError.malformedResponse
        }
        let dto: EvaluateDTO
        do {
            dto = try Self.makeDecoder().decode(EvaluateDTO.self, from: data)
        } catch {
            throw TutorAIError.malformedResponse
        }
        guard let correctness = Correctness.parse(dto.correctness) else {
            throw TutorAIError.malformedResponse
        }
        let errorType = correctness == .incorrect ? ErrorType.parse(dto.errorType) : nil
        let explanation = dto.errorExplanation?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let feedback = dto.feedback?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let points = (dto.knowledgePoints ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return AIEvaluation(
            correctness: correctness,
            errorType: errorType,
            errorExplanation: explanation,
            feedback: feedback,
            confidence: Self.clamp(dto.confidence ?? 0.6),
            knowledgePoints: points
        )
    }

    public func generateVariants(_ input: VariantInput) async throws -> [Question] {
        let requestCount = max(1, min(input.count, 3))
        let messages = [
            WireMessage(role: "system", content: PromptBuilder.variantSystem(grade: input.grade)),
            WireMessage(role: "user", content: PromptBuilder.variantUser(input))
        ]
        let content = try await sendChat(messages: messages, jsonMode: true, temperature: 0.7, maxTokens: 2200)
        guard let data = AIJSONExtractor.extractJSONObject(from: content) else {
            throw TutorAIError.malformedResponse
        }
        let dto: VariantsDTO
        do {
            dto = try Self.makeDecoder().decode(VariantsDTO.self, from: data)
        } catch {
            throw TutorAIError.malformedResponse
        }
        let base = input.question
        let parentID = base.rootID
        var results: [Question] = []
        for item in dto.variants ?? [] {
            let stem = item.stem.trimmingCharacters(in: .whitespacesAndNewlines)
            let answer = item.answer.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !stem.isEmpty, !answer.isEmpty else { continue }
            let options = (item.options ?? []).filter { !$0.id.trimmingCharacters(in: .whitespaces).isEmpty && !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }
            var kind = AnswerKind.parse(item.answerKind) ?? Self.inferAnswerKind(answer: answer, options: options)
            if kind == .singleChoice && options.isEmpty {
                kind = .exactText
            }
            let hints = (item.hints ?? []).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            let steps = (item.steps ?? []).filter { !$0.title.trimmingCharacters(in: .whitespaces).isEmpty || !$0.detail.trimmingCharacters(in: .whitespaces).isEmpty }
            let points = (item.knowledgePoints ?? []).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            let parsedErrors = Self.parseErrorTypes(item.likelyErrorTypes)
            let question = Question(
                id: "ai-\(UUID().uuidString.lowercased())",
                subject: base.subject,
                grade: max(1, min(12, base.grade)),
                difficulty: base.difficulty,
                knowledgePoints: points.isEmpty ? base.knowledgePoints : points,
                stem: stem,
                options: kind == .singleChoice ? options : [],
                answer: answer,
                acceptedAnswers: (item.acceptedAnswers ?? []).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty },
                answerKind: kind,
                hints: hints.isEmpty ? LocalGuideBuilder.genericHints : Array(hints.prefix(3)),
                steps: steps.isEmpty ? [SolutionStep(title: "参考思路", detail: "按题目条件逐步列式，再核对每一步是否满足题意。")] : Array(steps.prefix(5)),
                commonMistakes: [],
                likelyErrorTypes: parsedErrors.isEmpty ? (base.likelyErrorTypes.isEmpty ? [.method] : base.likelyErrorTypes) : parsedErrors,
                followUps: [],
                rubric: [],
                estimatedMinutes: max(1, min(15, item.estimatedMinutes ?? base.estimatedMinutes)),
                origin: .aiGenerated,
                parentID: parentID,
                sourceLabel: "AI 同类题"
            )
            results.append(question)
            if results.count >= requestCount { break }
        }
        guard !results.isEmpty else { throw TutorAIError.malformedResponse }
        return results
    }

    public func verify(_ input: TutorVerifyInput) async throws -> AIVerification {
        let messages = [
            WireMessage(role: "system", content: PromptBuilder.verifySystem(grade: input.grade)),
            WireMessage(role: "user", content: PromptBuilder.verifyUser(input))
        ]
        let content = try await sendChat(messages: messages, jsonMode: true, temperature: 0.1, maxTokens: 1500)
        guard let data = AIJSONExtractor.extractJSONObject(from: content) else {
            throw TutorAIError.malformedResponse
        }
        let dto: VerifyDTO
        do {
            dto = try Self.makeDecoder().decode(VerifyDTO.self, from: data)
        } catch {
            throw TutorAIError.malformedResponse
        }
        guard let verdict = AIVerificationVerdict.parse(dto.verdict) else {
            throw TutorAIError.malformedResponse
        }
        let correctedAnswer = dto.correctedAnswer?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let correctedSteps = (dto.correctedSteps ?? []).filter {
            !$0.title.trimmingCharacters(in: .whitespaces).isEmpty || !$0.detail.trimmingCharacters(in: .whitespaces).isEmpty
        }
        let issues = (dto.issues ?? [])
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let clarification = dto.clarificationQuestion?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let summary = dto.summary?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return AIVerification(
            verdict: verdict,
            correctedAnswer: verdict == .revise ? correctedAnswer : "",
            correctedSteps: verdict == .revise ? Array(correctedSteps.prefix(5)) : [],
            issues: issues,
            clarificationQuestion: verdict == .needsClarification ? clarification : "",
            confidence: Self.clamp(dto.confidence ?? 0.6),
            summary: summary
        )
    }

    public func chat(_ input: TutorChatInput) async throws -> String {
        var messages = [WireMessage(role: "system", content: PromptBuilder.chatSystem(input: input))]
        for item in input.history.suffix(12) {
            messages.append(WireMessage(role: item.role.rawValue, content: item.content))
        }
        let content = try await sendChat(messages: messages, jsonMode: false, temperature: 0.6, maxTokens: 900)
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw TutorAIError.emptyResponse }
        return trimmed
    }

    // MARK: - Transport

    private func validate() throws {
        let scheme = configuration.baseURL.scheme?.lowercased()
        guard scheme == "https" || configuration.isLocalHost else {
            throw TutorAIError.invalidBaseURL
        }
        if configuration.provider == .deepseek, configuration.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw TutorAIError.notConfigured
        }
        guard !configuration.model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, configuration.baseURL.host != nil else {
            throw TutorAIError.notConfigured
        }
        if configuration.isLocalHost && scheme == "http" {
            return
        }
        guard scheme == "https" else { throw TutorAIError.invalidBaseURL }
    }

    private func sendChat(messages: [WireMessage], jsonMode: Bool, temperature: Double, maxTokens: Int?) async throws -> String {
        try validate()
        do {
            return try await perform(messages: messages, jsonMode: jsonMode, temperature: temperature, maxTokens: maxTokens)
        } catch TutorAIError.badRequest where jsonMode {
            // 部分兼容代理不支持 response_format，回退为纯提示词约束后重试一次。
            return try await perform(messages: messages, jsonMode: false, temperature: temperature, maxTokens: maxTokens)
        }
    }

    private func perform(messages: [WireMessage], jsonMode: Bool, temperature: Double, maxTokens: Int?) async throws -> String {
        let url = Self.chatCompletionsURL(for: configuration.baseURL)
        var request = URLRequest(url: url, timeoutInterval: 50)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let key = configuration.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !key.isEmpty {
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }
        let payload = ChatRequest(
            model: configuration.model.trimmingCharacters(in: .whitespacesAndNewlines),
            messages: messages,
            temperature: temperature,
            responseFormat: jsonMode ? ResponseFormat(type: "json_object") : nil,
            maxTokens: maxTokens
        )
        do {
            request.httpBody = try JSONEncoder().encode(payload)
        } catch {
            throw TutorAIError.badRequest("请求内容编码失败")
        }

        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await transport.send(request)
        } catch let error as TutorAIError {
            throw error
        } catch let error as URLError where error.code == .cancelled {
            throw TutorAIError.cancelled
        } catch let error as URLError {
            throw TutorAIError.network(error.localizedDescription)
        } catch {
            throw TutorAIError.network(error.localizedDescription)
        }

        guard (200..<300).contains(response.statusCode) else {
            throw Self.mapHTTPError(status: response.statusCode, data: data)
        }
        let decoded: ChatResponse
        do {
            decoded = try JSONDecoder().decode(ChatResponse.self, from: data)
        } catch {
            throw TutorAIError.malformedResponse
        }
        let content = decoded.choices.first?.message.content.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !content.isEmpty else { throw TutorAIError.emptyResponse }
        return content
    }

    static func mapHTTPError(status: Int, data: Data) -> TutorAIError {
        let message = (try? JSONDecoder().decode(APIErrorEnvelope.self, from: data))?.error.message
            ?? String(data: data.prefix(240), encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            ?? ""
        switch status {
        case 401, 403: return .invalidAPIKey
        case 402: return .insufficientBalance
        case 429: return .rateLimited
        case 500...599: return .serverBusy(status)
        default: return .badRequest(message.isEmpty ? "HTTP \(status)" : message)
        }
    }

    // MARK: - Helpers

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }

    private static func inferAnswerKind(answer: String, options: [QuestionOption]) -> AnswerKind {
        if !options.isEmpty { return .singleChoice }
        let compact = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        if !DeterministicGrader.parseNumericCandidates(compact).isEmpty, compact.count <= 32 {
            // “x=4”“5/6”“0.3” 等都适合数值判定；含中文解释的长答案不算。
            let numericOnly = compact.allSatisfy { character in
                character.isNumber || " +-*/().,=xXyYzZ%".contains(character) || character.isWhitespace
            }
            if numericOnly { return .numeric }
        }
        return compact.count <= 24 ? .exactText : .freeResponse
    }

    private static func parseErrorTypes(_ raw: [String]?) -> [ErrorType] {
        var result: [ErrorType] = []
        for value in raw ?? [] {
            guard let type = ErrorType.parse(value), !result.contains(type) else { continue }
            result.append(type)
        }
        return Array(result.prefix(3))
    }

    private static func clamp(_ value: Double) -> Double {
        guard value.isFinite else { return 0.5 }
        return min(max(value, 0), 1)
    }
}

// MARK: - Wire DTOs

private struct ResponseFormat: Encodable {
    let type: String
}

private struct ChatRequest: Encodable {
    let model: String
    let messages: [WireMessage]
    let temperature: Double
    let responseFormat: ResponseFormat?
    let maxTokens: Int?
    let stream = false

    enum CodingKeys: String, CodingKey {
        case model, messages, temperature, stream
        case responseFormat = "response_format"
        case maxTokens = "max_tokens"
    }
}

struct WireMessage: Codable, Equatable, Sendable {
    let role: String
    let content: String
}

private struct ChatResponse: Decodable {
    struct Choice: Decodable {
        let message: WireMessage
    }

    let choices: [Choice]
}

private struct APIErrorEnvelope: Decodable {
    struct APIError: Decodable {
        let message: String
    }

    let error: APIError
}

private struct PrepareDTO: Decodable {
    let referenceAnswer: String?
    let acceptedAnswers: [String]?
    let options: [QuestionOption]?
    let answerKind: String?
    let knowledgePoints: [String]?
    let hints: [String]?
    let steps: [SolutionStep]?
    let followUps: [String]?
    let likelyErrorTypes: [String]?
    let rubric: [String]?
    let feedback: String?
    let confidence: Double?
}

private struct EvaluateDTO: Decodable {
    let correctness: String?
    let errorType: String?
    let errorExplanation: String?
    let feedback: String?
    let confidence: Double?
    let knowledgePoints: [String]?
}

private struct VariantsDTO: Decodable {
    let variants: [VariantDTO]?
}

private struct VerifyDTO: Decodable {
    let verdict: String?
    let correctedAnswer: String?
    let correctedSteps: [SolutionStep]?
    let issues: [String]?
    let clarificationQuestion: String?
    let confidence: Double?
    let summary: String?
}

private struct VariantDTO: Decodable {
    let stem: String
    let options: [QuestionOption]?
    let answer: String
    let acceptedAnswers: [String]?
    let answerKind: String?
    let knowledgePoints: [String]?
    let hints: [String]?
    let steps: [SolutionStep]?
    let likelyErrorTypes: [String]?
    let estimatedMinutes: Int?
}
