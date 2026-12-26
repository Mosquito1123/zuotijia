import Foundation

public enum AttemptSource: String, Codable, Sendable, Hashable {
    case tutor
    case practice
    case review
    case variant
    case homeworkCheck = "homework_check"

    public var displayName: String {
        switch self {
        case .tutor: "答疑"
        case .practice: "练习"
        case .review: "复习"
        case .variant: "同类题"
        case .homeworkCheck: "作业检查"
        }
    }
}

public struct Attempt: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let questionID: String
    public let subject: Subject
    public let isCorrect: Bool
    public let skipped: Bool
    public let usedHints: Int
    public let errorType: ErrorType?
    public let durationSeconds: Double
    public let timestamp: Date
    public let source: AttemptSource
    public let isReview: Bool

    public init(
        id: UUID = UUID(),
        questionID: String,
        subject: Subject,
        isCorrect: Bool,
        skipped: Bool = false,
        usedHints: Int = 0,
        errorType: ErrorType? = nil,
        durationSeconds: Double,
        timestamp: Date,
        source: AttemptSource,
        isReview: Bool = false
    ) {
        self.id = id
        self.questionID = questionID
        self.subject = subject
        self.isCorrect = isCorrect
        self.skipped = skipped
        self.usedHints = usedHints
        self.errorType = errorType
        self.durationSeconds = max(0, durationSeconds)
        self.timestamp = timestamp
        self.source = source
        self.isReview = isReview
    }
}

public enum MasteryStatus: String, Codable, Sendable, Hashable, CaseIterable {
    case learning
    case reviewing
    case mastered

    public var displayName: String {
        switch self {
        case .learning: "待巩固"
        case .reviewing: "复习中"
        case .mastered: "已掌握"
        }
    }
}

/// 学习进度的纯数据快照，供计划、报告和调度算法使用。
public struct ProgressSummary: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let subject: Subject
    public let status: MasteryStatus
    public let errorType: ErrorType?
    public let knowledgePoints: [String]
    public let addedAt: Date
    public let updatedAt: Date
    public let nextReviewAt: Date?
    public let intervalIndex: Int
    public let correctStreak: Int
    public let wrongCount: Int

    public init(
        id: String,
        subject: Subject,
        status: MasteryStatus,
        errorType: ErrorType?,
        knowledgePoints: [String],
        addedAt: Date,
        updatedAt: Date,
        nextReviewAt: Date?,
        intervalIndex: Int,
        correctStreak: Int,
        wrongCount: Int
    ) {
        self.id = id
        self.subject = subject
        self.status = status
        self.errorType = errorType
        self.knowledgePoints = knowledgePoints
        self.addedAt = addedAt
        self.updatedAt = updatedAt
        self.nextReviewAt = nextReviewAt
        self.intervalIndex = intervalIndex
        self.correctStreak = correctStreak
        self.wrongCount = wrongCount
    }
}

public struct ProfileSnapshot: Codable, Hashable, Sendable {
    public var displayName: String
    public var grade: Int
    public var dailyGoalMinutes: Int
    public var preferredSubjects: [Subject]

    public init(displayName: String = "同学", grade: Int = 7, dailyGoalMinutes: Int = 15, preferredSubjects: [Subject] = Subject.defaultSelection) {
        self.displayName = displayName
        self.grade = grade
        self.dailyGoalMinutes = dailyGoalMinutes
        self.preferredSubjects = preferredSubjects
    }

    public var stageName: String {
        switch grade {
        case 1...6: "小学"
        case 7...9: "初中"
        default: "高中"
        }
    }

    public var gradeName: String {
        let names = ["一年级", "二年级", "三年级", "四年级", "五年级", "六年级", "七年级", "八年级", "九年级", "高一", "高二", "高三"]
        let index = min(max(grade, 1), 12) - 1
        return names[index]
    }
}

public struct HomeworkTask: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var title: String
    public var subject: Subject
    public var isDone: Bool
    public var createdAt: Date
    public var completedAt: Date?

    public init(id: UUID = UUID(), title: String, subject: Subject, isDone: Bool = false, createdAt: Date, completedAt: Date? = nil) {
        self.id = id
        self.title = title
        self.subject = subject
        self.isDone = isDone
        self.createdAt = createdAt
        self.completedAt = completedAt
    }
}
