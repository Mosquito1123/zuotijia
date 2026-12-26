import Foundation

public enum AnswerKind: String, Codable, Sendable, Hashable {
    case singleChoice = "single_choice"
    case numeric
    case exactText = "exact_text"
    case freeResponse = "free_response"

    public static func parse(_ raw: String?) -> AnswerKind? {
        guard let raw else { return nil }
        let value = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "-", with: "_")
            .replacingOccurrences(of: " ", with: "_")
        switch value {
        case "single_choice", "choice", "multiple_choice", "选择题": return .singleChoice
        case "numeric", "number", "calculation", "数值", "计算题": return .numeric
        case "exact_text", "text", "fill_blank", "short_answer", "填空", "简答": return .exactText
        case "free_response", "free", "subjective", "open", "解答题", "主观题": return .freeResponse
        default: return nil
        }
    }
}

public enum QuestionOrigin: String, Codable, Sendable, Hashable {
    case curated
    case curatedVariant = "curated_variant"
    case aiPrepared = "ai_prepared"
    case aiGenerated = "ai_generated"
    case localGuide = "local_guide"

    public var isAIGenerated: Bool {
        self == .aiPrepared || self == .aiGenerated
    }
}

public struct QuestionOption: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public let text: String

    public init(id: String, text: String) {
        self.id = id
        self.text = text
    }
}

public struct SolutionStep: Codable, Hashable, Sendable, Identifiable {
    public let title: String
    public let detail: String

    public init(title: String, detail: String) {
        self.title = title
        self.detail = detail
    }

    public var id: String { "\(title)|\(detail)" }
}

public struct CommonMistake: Codable, Hashable, Sendable {
    public let answer: String
    public let errorType: ErrorType
    public let message: String

    enum CodingKeys: String, CodingKey {
        case answer
        case errorType = "error_type"
        case message
    }

    public init(answer: String, errorType: ErrorType, message: String) {
        self.answer = answer
        self.errorType = errorType
        self.message = message
    }
}

public struct FollowUp: Codable, Hashable, Sendable, Identifiable {
    public let question: String
    public let answer: String

    public init(question: String, answer: String = "") {
        self.question = question
        self.answer = answer
    }

    public var id: String { question }
}

/// 一道可学习、可判题、可归因、可生成同类题的完整题目。
public struct Question: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let subject: Subject
    public let grade: Int
    public let difficulty: Int
    public let knowledgePoints: [String]
    public let stem: String
    public let options: [QuestionOption]
    public let answer: String
    public let acceptedAnswers: [String]
    public let answerKind: AnswerKind
    public let hints: [String]
    public let steps: [SolutionStep]
    public let commonMistakes: [CommonMistake]
    public let likelyErrorTypes: [ErrorType]
    public let followUps: [FollowUp]
    public let rubric: [String]
    public let estimatedMinutes: Int
    public let origin: QuestionOrigin
    public let parentID: String?
    public let sourceLabel: String

    enum CodingKeys: String, CodingKey {
        case id, subject, grade, difficulty
        case knowledgePoints = "knowledge_points"
        case stem, options, answer
        case acceptedAnswers = "accepted_answers"
        case answerKind = "answer_kind"
        case hints, steps
        case commonMistakes = "common_mistakes"
        case likelyErrorTypes = "likely_error_types"
        case followUps = "follow_ups"
        case rubric
        case estimatedMinutes = "estimated_minutes"
        case origin
        case parentID = "parent_id"
        case sourceLabel = "source_label"
    }

    public init(
        id: String,
        subject: Subject,
        grade: Int,
        difficulty: Int = 2,
        knowledgePoints: [String] = [],
        stem: String,
        options: [QuestionOption] = [],
        answer: String,
        acceptedAnswers: [String]? = nil,
        answerKind: AnswerKind,
        hints: [String] = [],
        steps: [SolutionStep] = [],
        commonMistakes: [CommonMistake] = [],
        likelyErrorTypes: [ErrorType] = [],
        followUps: [FollowUp] = [],
        rubric: [String] = [],
        estimatedMinutes: Int = 3,
        origin: QuestionOrigin = .curated,
        parentID: String? = nil,
        sourceLabel: String = "原创示例题"
    ) {
        self.id = id
        self.subject = subject
        self.grade = grade
        self.difficulty = difficulty
        self.knowledgePoints = knowledgePoints
        self.stem = stem
        self.options = options
        self.answer = answer
        self.acceptedAnswers = Question.normalizedAcceptedAnswers(answer: answer, candidates: acceptedAnswers ?? [answer])
        self.answerKind = answerKind
        self.hints = hints
        self.steps = steps
        self.commonMistakes = commonMistakes
        self.likelyErrorTypes = likelyErrorTypes
        self.followUps = followUps
        self.rubric = rubric
        self.estimatedMinutes = max(1, estimatedMinutes)
        self.origin = origin
        self.parentID = parentID
        self.sourceLabel = sourceLabel
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        subject = try container.decode(Subject.self, forKey: .subject)
        grade = try container.decode(Int.self, forKey: .grade)
        difficulty = try container.decodeIfPresent(Int.self, forKey: .difficulty) ?? 2
        knowledgePoints = try container.decodeIfPresent([String].self, forKey: .knowledgePoints) ?? []
        stem = try container.decode(String.self, forKey: .stem)
        options = try container.decodeIfPresent([QuestionOption].self, forKey: .options) ?? []
        answer = try container.decode(String.self, forKey: .answer)
        answerKind = try container.decode(AnswerKind.self, forKey: .answerKind)
        let decodedAccepted = try container.decodeIfPresent([String].self, forKey: .acceptedAnswers) ?? [answer]
        acceptedAnswers = Question.normalizedAcceptedAnswers(answer: answer, candidates: decodedAccepted)
        hints = try container.decodeIfPresent([String].self, forKey: .hints) ?? []
        steps = try container.decodeIfPresent([SolutionStep].self, forKey: .steps) ?? []
        commonMistakes = try container.decodeIfPresent([CommonMistake].self, forKey: .commonMistakes) ?? []
        likelyErrorTypes = try container.decodeIfPresent([ErrorType].self, forKey: .likelyErrorTypes) ?? []
        followUps = try container.decodeIfPresent([FollowUp].self, forKey: .followUps) ?? []
        rubric = try container.decodeIfPresent([String].self, forKey: .rubric) ?? []
        estimatedMinutes = max(1, try container.decodeIfPresent(Int.self, forKey: .estimatedMinutes) ?? 3)
        origin = try container.decodeIfPresent(QuestionOrigin.self, forKey: .origin) ?? .curated
        parentID = try container.decodeIfPresent(String.self, forKey: .parentID)
        sourceLabel = try container.decodeIfPresent(String.self, forKey: .sourceLabel)
            ?? (origin == .curatedVariant ? "原创变式题" : "原创示例题")
    }

    private static func normalizedAcceptedAnswers(answer: String, candidates: [String]) -> [String] {
        var values: [String] = []
        for candidate in [answer] + candidates where !candidate.isEmpty && !values.contains(candidate) {
            values.append(candidate)
        }
        return values
    }

    public var isCurated: Bool { origin == .curated || origin == .curatedVariant }
    public var isAIGenerated: Bool { origin.isAIGenerated }
    public var isLocalGuide: Bool { origin == .localGuide }
    public var needsSelfAssessment: Bool { answerKind == .freeResponse || answer.isEmpty }
    public var rootID: String { parentID ?? id }

    public var difficultyLabel: String {
        switch difficulty {
        case ...1: "基础"
        case 2: "巩固"
        default: "挑战"
        }
    }
}
