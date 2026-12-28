import Foundation

/// 针对单道题的 AI 能力输入输出。所有实现（DeepSeek / 自定义代理 / 测试替身）共用同一套协议。
public struct AIConfiguration: Equatable, Sendable {
    public enum Provider: String, Codable, Sendable, CaseIterable {
        case deepseek
        case custom

        public var displayName: String {
            switch self {
            case .deepseek: "DeepSeek"
            case .custom: "自定义 / 代理"
            }
        }
    }

    public var provider: Provider
    public var baseURL: URL
    public var model: String
    public var apiKey: String

    public init(provider: Provider, baseURL: URL, model: String, apiKey: String) {
        self.provider = provider
        self.baseURL = baseURL
        self.model = model
        self.apiKey = apiKey
    }

    public static let deepSeekBaseURL = URL(string: "https://api.deepseek.com")!
    public static let deepSeekModel = "deepseek-chat"

    public static func deepSeek(apiKey: String) -> AIConfiguration {
        AIConfiguration(provider: .deepseek, baseURL: deepSeekBaseURL, model: deepSeekModel, apiKey: apiKey)
    }

    public var teacherName: String {
        provider == .deepseek ? "DeepSeek 老师" : "AI 老师"
    }

    /// DeepSeek 直连必须有 Key；自定义代理可以把鉴权放在代理侧，因此允许空 Key。
    public var isUsable: Bool {
        let trimmedModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedModel.isEmpty else { return false }
        guard let scheme = baseURL.scheme?.lowercased(), scheme == "https" || isLocalHost else { return false }
        if provider == .deepseek {
            return !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return baseURL.host != nil
    }

    public var isLocalHost: Bool {
        guard let host = baseURL.host?.lowercased() else { return false }
        return host == "localhost" || host == "127.0.0.1" || host == "::1"
    }
}

public struct PreparedTutorQuestion: Codable, Equatable, Sendable {
    public var referenceAnswer: String
    public var acceptedAnswers: [String]
    public var options: [QuestionOption]
    public var answerKind: AnswerKind
    public var knowledgePoints: [String]
    public var hints: [String]
    public var steps: [SolutionStep]
    public var followUps: [String]
    public var likelyErrorTypes: [ErrorType]
    public var rubric: [String]
    public var feedback: String
    public var confidence: Double

    public init(
        referenceAnswer: String,
        acceptedAnswers: [String] = [],
        options: [QuestionOption] = [],
        answerKind: AnswerKind = .exactText,
        knowledgePoints: [String] = [],
        hints: [String] = [],
        steps: [SolutionStep] = [],
        followUps: [String] = [],
        likelyErrorTypes: [ErrorType] = [],
        rubric: [String] = [],
        feedback: String = "",
        confidence: Double = 0
    ) {
        self.referenceAnswer = referenceAnswer
        self.acceptedAnswers = acceptedAnswers
        self.options = options
        self.answerKind = answerKind
        self.knowledgePoints = knowledgePoints
        self.hints = hints
        self.steps = steps
        self.followUps = followUps
        self.likelyErrorTypes = likelyErrorTypes
        self.rubric = rubric
        self.feedback = feedback
        self.confidence = confidence
    }

    /// 转换为可学习、可持久化的题目。对缺省字段做温和兜底，避免远端返回不完整时流程中断。
    public func makeQuestion(stem: String, subject: Subject, grade: Int) -> Question {
        let trimmedAnswer = referenceAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
        var kind = answerKind
        if kind == .singleChoice && options.isEmpty {
            kind = .exactText
        }
        if trimmedAnswer.isEmpty {
            kind = .freeResponse
        }
        let cleanedHints = hints.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let finalHints = cleanedHints.isEmpty ? LocalGuideBuilder.genericHints : Array(cleanedHints.prefix(3))
        let cleanedSteps = steps.filter { !$0.title.isEmpty || !$0.detail.isEmpty }
        let finalSteps = cleanedSteps.isEmpty
            ? [SolutionStep(title: "参考思路", detail: "先回到题目条件，逐步核对参考思路，再独立重做一次。")]
            : cleanedSteps
        let uniqueAccepted = ([trimmedAnswer] + acceptedAnswers)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .reduce(into: [String]()) { result, value in
                if !result.contains(value) { result.append(value) }
            }
        let cleanFollowUps = followUps
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .prefix(4)
            .map { FollowUp(question: $0) }
        return Question(
            id: "ai-\(UUID().uuidString.lowercased())",
            subject: subject,
            grade: grade,
            difficulty: 2,
            knowledgePoints: knowledgePoints.isEmpty ? ["综合应用"] : knowledgePoints,
            stem: stem,
            options: kind == .singleChoice ? options : [],
            answer: trimmedAnswer,
            acceptedAnswers: uniqueAccepted.isEmpty ? [trimmedAnswer] : uniqueAccepted,
            answerKind: kind,
            hints: finalHints,
            steps: finalSteps,
            commonMistakes: [],
            likelyErrorTypes: likelyErrorTypes.isEmpty ? [.concept, .method, .calculation, .reading, .steps] : likelyErrorTypes,
            followUps: Array(cleanFollowUps),
            rubric: rubric,
            estimatedMinutes: 4,
            origin: .aiPrepared,
            parentID: nil,
            sourceLabel: "AI 老师解析"
        )
    }
}

public enum Correctness: String, Codable, Sendable, Hashable {
    case correct
    case incorrect
    case needsReview = "needs_review"

    public static func parse(_ raw: String?) -> Correctness? {
        let value = raw?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            .replacingOccurrences(of: "-", with: "_")
            .replacingOccurrences(of: " ", with: "_")
        switch value {
        case "correct", "right", "正确": return .correct
        case "incorrect", "wrong", "错误": return .incorrect
        case "needs_review", "uncertain", "partial", "待确认", "需复核": return .needsReview
        default: return nil
        }
    }
}

public struct AIEvaluation: Equatable, Sendable {
    public var correctness: Correctness
    public var errorType: ErrorType?
    public var errorExplanation: String
    public var feedback: String
    public var confidence: Double
    public var knowledgePoints: [String]

    public init(
        correctness: Correctness,
        errorType: ErrorType? = nil,
        errorExplanation: String = "",
        feedback: String = "",
        confidence: Double = 0,
        knowledgePoints: [String] = []
    ) {
        self.correctness = correctness
        self.errorType = errorType
        self.errorExplanation = errorExplanation
        self.feedback = feedback
        self.confidence = confidence
        self.knowledgePoints = knowledgePoints
    }
}

public struct TutorPrepareInput: Sendable, Equatable {
    public var questionText: String
    public var subject: Subject
    public var grade: Int
    public var imageContext: String?

    public init(questionText: String, subject: Subject, grade: Int, imageContext: String? = nil) {
        self.questionText = questionText
        self.subject = subject
        self.grade = grade
        self.imageContext = imageContext
    }
}

public struct TutorEvaluateInput: Sendable, Equatable {
    public var question: Question
    public var studentAnswer: String
    public var grade: Int

    public init(question: Question, studentAnswer: String, grade: Int) {
        self.question = question
        self.studentAnswer = studentAnswer
        self.grade = grade
    }
}

public struct VariantInput: Sendable, Equatable {
    public var question: Question
    public var referenceAnswer: String
    public var count: Int
    public var grade: Int

    public init(question: Question, referenceAnswer: String, count: Int = 2, grade: Int) {
        self.question = question
        self.referenceAnswer = referenceAnswer
        self.count = count
        self.grade = grade
    }
}

/// 独立验算：AI 解完题后再做一次“复核老师”，检查 OCR 是否完整、答案和步骤是否自洽。
public enum AIVerificationVerdict: String, Codable, Sendable, Equatable {
    case verified
    case revise
    case needsClarification = "needs_clarification"

    public static func parse(_ raw: String?) -> AIVerificationVerdict? {
        let value = raw?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            .replacingOccurrences(of: "-", with: "_")
            .replacingOccurrences(of: " ", with: "_")
        switch value {
        case "verified", "pass", "ok", "通过", "正确": return .verified
        case "revise", "corrected", "fix", "修正": return .revise
        case "needs_clarification", "clarify", "unclear", "incomplete", "需确认", "不完整": return .needsClarification
        default: return nil
        }
    }
}

public struct AIVerification: Equatable, Sendable {
    public var verdict: AIVerificationVerdict
    public var correctedAnswer: String
    public var correctedSteps: [SolutionStep]
    public var issues: [String]
    public var clarificationQuestion: String
    public var confidence: Double
    public var summary: String

    public init(
        verdict: AIVerificationVerdict,
        correctedAnswer: String = "",
        correctedSteps: [SolutionStep] = [],
        issues: [String] = [],
        clarificationQuestion: String = "",
        confidence: Double = 0,
        summary: String = ""
    ) {
        self.verdict = verdict
        self.correctedAnswer = correctedAnswer
        self.correctedSteps = correctedSteps
        self.issues = issues
        self.clarificationQuestion = clarificationQuestion
        self.confidence = confidence
        self.summary = summary
    }
}

public struct TutorVerifyInput: Sendable, Equatable {
    public var question: Question
    public var grade: Int
    public var originalText: String

    public init(question: Question, grade: Int, originalText: String) {
        self.question = question
        self.grade = grade
        self.originalText = originalText
    }
}

public struct AIMessage: Codable, Hashable, Sendable, Identifiable {
    public enum Role: String, Codable, Sendable { case user, assistant }
    public let id: UUID
    public let role: Role
    public let content: String

    public init(id: UUID = UUID(), role: Role, content: String) {
        self.id = id
        self.role = role
        self.content = content
    }
}

public struct TutorChatInput: Sendable, Equatable {
    public var question: Question?
    public var referenceAnswer: String?
    public var grade: Int
    public var history: [AIMessage]

    public init(question: Question?, referenceAnswer: String?, grade: Int, history: [AIMessage]) {
        self.question = question
        self.referenceAnswer = referenceAnswer
        self.grade = grade
        self.history = history
    }
}

public protocol TutorAIProviding: Sendable {
    func testConnection() async throws -> String
    func prepare(_ input: TutorPrepareInput) async throws -> PreparedTutorQuestion
    func evaluate(_ input: TutorEvaluateInput) async throws -> AIEvaluation
    func generateVariants(_ input: VariantInput) async throws -> [Question]
    func chat(_ input: TutorChatInput) async throws -> String
    /// 独立复核题目与解答；可能修正答案/步骤，或指出题目识别不完整需要确认。
    func verify(_ input: TutorVerifyInput) async throws -> AIVerification
}

public extension Question {
    /// 应用复核结果：仅在复核给出明确修正时返回新题，否则原样返回。
    func applying(_ verification: AIVerification) -> Question {
        let correctedAnswer = verification.correctedAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
        let correctedSteps = verification.correctedSteps.filter { !$0.title.trimmingCharacters(in: .whitespaces).isEmpty || !$0.detail.trimmingCharacters(in: .whitespaces).isEmpty }
        guard verification.verdict == .revise, !correctedAnswer.isEmpty || !correctedSteps.isEmpty else {
            return self
        }
        let finalAnswer = correctedAnswer.isEmpty ? answer : correctedAnswer
        let finalSteps = correctedSteps.isEmpty ? steps : Array(correctedSteps.prefix(5))
        var finalAccepted = finalAnswer == answer ? acceptedAnswers : [finalAnswer] + acceptedAnswers.filter { $0 != answer && $0 != finalAnswer }
        if finalAccepted.isEmpty { finalAccepted = [finalAnswer] }
        return Question(
            id: id,
            subject: subject,
            grade: grade,
            difficulty: difficulty,
            knowledgePoints: knowledgePoints,
            stem: stem,
            options: options,
            answer: finalAnswer,
            acceptedAnswers: finalAccepted,
            answerKind: answerKind,
            hints: hints,
            steps: finalSteps,
            commonMistakes: commonMistakes,
            likelyErrorTypes: likelyErrorTypes,
            followUps: followUps,
            rubric: rubric,
            estimatedMinutes: estimatedMinutes,
            origin: origin,
            parentID: parentID,
            sourceLabel: sourceLabel
        )
    }
}

public enum TutorAIError: LocalizedError, Equatable, Sendable {
    case notConfigured
    case invalidBaseURL
    case invalidAPIKey
    case insufficientBalance
    case rateLimited
    case serverBusy(Int)
    case badRequest(String)
    case network(String)
    case malformedResponse
    case emptyResponse
    case cancelled

    public var errorDescription: String? {
        switch self {
        case .notConfigured:
            "还没有配置 AI 老师。"
        case .invalidBaseURL:
            "接口地址不可用，请使用 https:// 开头的地址（本机调试可用 localhost）。"
        case .invalidAPIKey:
            "API Key 无效或没有权限，请检查后重试。"
        case .insufficientBalance:
            "AI 账户余额不足，请到服务商平台充值后再试。"
        case .rateLimited:
            "AI 老师现在有点忙，请稍等几秒再试。"
        case .serverBusy:
            "AI 服务暂时不可用，请稍后再试。"
        case .badRequest(let message):
            "请求没有被 AI 服务接受：\(message)"
        case .network(let message):
            "网络连接失败：\(message)"
        case .malformedResponse:
            "AI 老师的回答格式不完整，请再试一次。"
        case .emptyResponse:
            "AI 老师这次没有返回内容，请再试一次。"
        case .cancelled:
            "请求已取消。"
        }
    }
}
