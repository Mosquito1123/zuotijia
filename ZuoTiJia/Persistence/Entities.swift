import Foundation
import SwiftData
import ZuoTiJiaCore

enum QuestionCodec {
    static func encode(_ question: Question) -> Data {
        (try? JSONEncoder().encode(question)) ?? Data()
    }

    static func decode(_ data: Data) -> Question? {
        try? JSONDecoder().decode(Question.self, from: data)
    }
}

@Model
final class ProfileEntity {
    @Attribute(.unique) var id: UUID
    var displayName: String
    var grade: Int
    var dailyGoalMinutes: Int
    var preferredSubjectsRaw: String
    var hasCompletedOnboarding: Bool
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        displayName: String = "同学",
        grade: Int = 7,
        dailyGoalMinutes: Int = 15,
        preferredSubjects: [Subject] = Subject.defaultSelection,
        hasCompletedOnboarding: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.displayName = displayName
        self.grade = grade
        self.dailyGoalMinutes = dailyGoalMinutes
        self.preferredSubjectsRaw = preferredSubjects.map(\.rawValue).joined(separator: ",")
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var preferredSubjects: [Subject] {
        get {
            let parsed = preferredSubjectsRaw.split(separator: ",").compactMap { Subject(rawValue: String($0)) }
            return parsed.isEmpty ? Subject.defaultSelection : parsed
        }
        set {
            let unique = Subject.allCases.filter { newValue.contains($0) }
            preferredSubjectsRaw = (unique.isEmpty ? Subject.defaultSelection : unique).map(\.rawValue).joined(separator: ",")
        }
    }

    var snapshot: ProfileSnapshot {
        ProfileSnapshot(
            displayName: displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "同学" : displayName,
            grade: min(max(grade, 1), 12),
            dailyGoalMinutes: max(5, dailyGoalMinutes),
            preferredSubjects: preferredSubjects
        )
    }
}

@Model
final class AttemptEntity {
    @Attribute(.unique) var id: UUID
    var questionKey: String
    var subjectRaw: String
    var isCorrect: Bool
    var skipped: Bool
    var usedHints: Int
    var errorTypeRaw: String?
    var durationSeconds: Double
    var timestamp: Date
    var sourceRaw: String
    var isReview: Bool

    init(attempt: Attempt) {
        self.id = attempt.id
        self.questionKey = attempt.questionID
        self.subjectRaw = attempt.subject.rawValue
        self.isCorrect = attempt.isCorrect
        self.skipped = attempt.skipped
        self.usedHints = attempt.usedHints
        self.errorTypeRaw = attempt.errorType?.rawValue
        self.durationSeconds = attempt.durationSeconds
        self.timestamp = attempt.timestamp
        self.sourceRaw = attempt.source.rawValue
        self.isReview = attempt.isReview
    }

    var errorType: ErrorType? {
        errorTypeRaw.flatMap(ErrorType.init(rawValue:))
    }

    var questionID: String { questionKey }

    var source: AttemptSource {
        AttemptSource(rawValue: sourceRaw) ?? .tutor
    }

    var core: Attempt {
        Attempt(
            id: id,
            questionID: questionKey,
            subject: Subject(rawValue: subjectRaw) ?? .math,
            isCorrect: isCorrect,
            skipped: skipped,
            usedHints: usedHints,
            errorType: errorTypeRaw.flatMap(ErrorType.init(rawValue:)),
            durationSeconds: durationSeconds,
            timestamp: timestamp,
            source: AttemptSource(rawValue: sourceRaw) ?? .tutor,
            isReview: isReview
        )
    }
}

@Model
final class ProgressEntity {
    @Attribute(.unique) var id: String
    var questionData: Data
    var subjectRaw: String
    var statusRaw: String
    var inMistakeBook: Bool
    var addedAt: Date
    var updatedAt: Date
    var nextReviewAt: Date?
    var intervalIndex: Int
    var correctStreak: Int
    var wrongCount: Int
    var errorTypeRaw: String?
    var errorNote: String
    var lastAttemptAt: Date?
    var lastUsedHints: Int
    var isAIGenerated: Bool

    init(
        id: String,
        questionData: Data,
        subject: Subject,
        status: MasteryStatus,
        inMistakeBook: Bool = true,
        addedAt: Date,
        updatedAt: Date,
        nextReviewAt: Date?,
        intervalIndex: Int,
        correctStreak: Int,
        wrongCount: Int,
        errorType: ErrorType?,
        errorNote: String = "",
        lastAttemptAt: Date? = nil,
        lastUsedHints: Int = 0,
        isAIGenerated: Bool = false
    ) {
        self.id = id
        self.questionData = questionData
        self.subjectRaw = subject.rawValue
        self.statusRaw = status.rawValue
        self.inMistakeBook = inMistakeBook
        self.addedAt = addedAt
        self.updatedAt = updatedAt
        self.nextReviewAt = nextReviewAt
        self.intervalIndex = intervalIndex
        self.correctStreak = correctStreak
        self.wrongCount = wrongCount
        self.errorTypeRaw = errorType?.rawValue
        self.errorNote = errorNote
        self.lastAttemptAt = lastAttemptAt
        self.lastUsedHints = lastUsedHints
        self.isAIGenerated = isAIGenerated
    }

    var subject: Subject {
        Subject(rawValue: subjectRaw) ?? .math
    }

    var status: MasteryStatus {
        MasteryStatus(rawValue: statusRaw) ?? .learning
    }

    var errorType: ErrorType? {
        errorTypeRaw.flatMap(ErrorType.init(rawValue:))
    }

    var question: Question? {
        QuestionCodec.decode(questionData)
    }

    var reviewState: ReviewState? {
        guard let nextReviewAt else { return nil }
        return ReviewState(
            intervalIndex: intervalIndex,
            correctStreak: correctStreak,
            nextReviewAt: nextReviewAt,
            status: status
        )
    }

    var summary: ProgressSummary {
        ProgressSummary(
            id: id,
            subject: subject,
            status: status,
            errorType: errorType,
            knowledgePoints: question?.knowledgePoints ?? [],
            addedAt: addedAt,
            updatedAt: updatedAt,
            nextReviewAt: nextReviewAt,
            intervalIndex: intervalIndex,
            correctStreak: correctStreak,
            wrongCount: wrongCount
        )
    }

    func apply(state: ReviewState, now: Date) {
        statusRaw = state.status.rawValue
        intervalIndex = state.intervalIndex
        correctStreak = state.correctStreak
        nextReviewAt = state.nextReviewAt
        updatedAt = now
    }
}

@Model
final class HomeworkTaskEntity {
    @Attribute(.unique) var id: UUID
    var title: String
    var subjectRaw: String
    var isDone: Bool
    var createdAt: Date
    var completedAt: Date?

    init(task: HomeworkTask) {
        self.id = task.id
        self.title = task.title
        self.subjectRaw = task.subject.rawValue
        self.isDone = task.isDone
        self.createdAt = task.createdAt
        self.completedAt = task.completedAt
    }

    var subject: Subject {
        Subject(rawValue: subjectRaw) ?? .math
    }

    var core: HomeworkTask {
        HomeworkTask(
            id: id,
            title: title,
            subject: subject,
            isDone: isDone,
            createdAt: createdAt,
            completedAt: completedAt
        )
    }
}

@Model
final class ChatMessageEntity {
    @Attribute(.unique) var id: UUID
    var questionKey: String
    var roleRaw: String
    var content: String
    var createdAt: Date

    init(id: UUID = UUID(), questionKey: String, role: AIMessage.Role, content: String, createdAt: Date = .now) {
        self.id = id
        self.questionKey = questionKey
        self.roleRaw = role.rawValue
        self.content = content
        self.createdAt = createdAt
    }

    var role: AIMessage.Role {
        AIMessage.Role(rawValue: roleRaw) ?? .assistant
    }

    var core: AIMessage {
        AIMessage(id: id, role: role, content: content)
    }
}
