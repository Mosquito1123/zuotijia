import Foundation

public struct DailyPlan: Equatable, Sendable {
    public let dueReviewIDs: [String]
    public let practiceQuestionIDs: [String]
    public let focusSubject: Subject
    public let focusKnowledgePoints: [String]
    public let headline: String
    public let reason: String
    public let targetMinutes: Int
    public let estimatedMinutes: Int

    public var totalQuestions: Int { dueReviewIDs.count + practiceQuestionIDs.count }
    public var reviewCount: Int { dueReviewIDs.count }
    public var practiceCount: Int { practiceQuestionIDs.count }
}

/// 今日计划：先复习到期错题（最多 3 道，避免压迫感），再围绕最薄弱的学科/知识点练 5 道题。
public enum DailyPlanBuilder {
    public static let dueReviewLimit = 3
    public static let practiceCount = 5

    public static func build(
        profile: ProfileSnapshot,
        progress: [ProgressSummary],
        attemptsToday: [Attempt] = [],
        library: SeedLibrary,
        now: Date,
        calendar: Calendar = .current
    ) -> DailyPlan {
        let due = progress
            .filter { SpacedRepetitionScheduler.isDue(nextReviewAt: $0.nextReviewAt, now: now, calendar: calendar) }
            .sorted { lhs, rhs in
                let left = lhs.nextReviewAt ?? .distantPast
                let right = rhs.nextReviewAt ?? .distantPast
                if left != right { return left < right }
                if lhs.wrongCount != rhs.wrongCount { return lhs.wrongCount > rhs.wrongCount }
                return lhs.id < rhs.id
            }
        let dueIDs = Array(due.prefix(dueReviewLimit).map(\.id))

        let preferred = profile.preferredSubjects.isEmpty ? [Subject.math] : profile.preferredSubjects
        let active = progress.filter { $0.status != .mastered }
        let weakPoints = rankedWeakPoints(progress: active)
        let topWeak = weakPoints.first
        var focusSubject = topWeak?.subject ?? preferred.first ?? .math
        var focusPoints = weakPoints
            .filter { $0.subject == focusSubject }
            .prefix(2)
            .map(\.name)

        let excluded = Set(dueIDs + progress.filter { $0.status == .mastered }.map(\.id))
        var practiceIDs: [String] = []
        var candidateSubjects = [focusSubject]
        for subject in preferred + Subject.allCases where !candidateSubjects.contains(subject) {
            candidateSubjects.append(subject)
        }
        for subject in candidateSubjects {
            let questions = library.recommendedQuestions(
                subject: subject,
                knowledgePoints: subject == focusSubject ? Array(focusPoints) : [],
                grade: profile.grade,
                excluding: excluded,
                limit: practiceCount
            )
            if !questions.isEmpty {
                focusSubject = subject
                practiceIDs = questions.map(\.id)
                if subject != (topWeak?.subject ?? preferred.first ?? .math) {
                    focusPoints = []
                }
                break
            }
        }
        if practiceIDs.isEmpty {
            // 题库极小时仍展示学科，不强行编造题目。
            focusPoints = []
        }

        let isDiagnostic = progress.isEmpty && dueIDs.isEmpty
        let headline: String
        let reason: String
        if isDiagnostic {
            headline = "先做一次小热身"
            reason = "\(practiceIDs.count) 道\(focusSubject.displayName)题，帮 AI 老师了解你的起点"
        } else if let first = focusPoints.first {
            headline = "把「\(first)」练熟"
            if dueIDs.isEmpty {
                reason = "根据你的错题，安排了 \(focusSubject.displayName) 专项巩固"
            } else {
                reason = "先复习 \(dueIDs.count) 道到期错题，再攻克「\(first)」"
            }
        } else if !dueIDs.isEmpty {
            headline = "先把错题捡回来"
            reason = "\(dueIDs.count) 道错题到期了，复习完再用新题巩固"
        } else {
            headline = "今天练练\(focusSubject.displayName)"
            reason = "保持手感，每天进步一点点"
        }

        let practiceQuestions = practiceIDs.compactMap { library.question(id: $0) }
        let estimated = dueIDs.count * 2 + practiceQuestions.reduce(0) { $0 + $1.estimatedMinutes }
        return DailyPlan(
            dueReviewIDs: dueIDs,
            practiceQuestionIDs: practiceIDs,
            focusSubject: focusSubject,
            focusKnowledgePoints: focusPoints,
            headline: headline,
            reason: reason,
            targetMinutes: max(5, profile.dailyGoalMinutes),
            estimatedMinutes: estimated
        )
    }

    private struct WeakPoint {
        let name: String
        let count: Int
        let subject: Subject
    }

    private static func rankedWeakPoints(progress: [ProgressSummary]) -> [WeakPoint] {
        var counts: [String: Int] = [:]
        var subjects: [String: Subject] = [:]
        for item in progress {
            for point in item.knowledgePoints where !point.isEmpty {
                counts[point, default: 0] += 1
                if subjects[point] == nil { subjects[point] = item.subject }
            }
        }
        return counts
            .compactMap { name, count -> WeakPoint? in
                guard let subject = subjects[name] else { return nil }
                return WeakPoint(name: name, count: count, subject: subject)
            }
            .sorted { lhs, rhs in
                if lhs.count != rhs.count { return lhs.count > rhs.count }
                let leftIndex = Subject.allCases.firstIndex(of: lhs.subject) ?? 0
                let rightIndex = Subject.allCases.firstIndex(of: rhs.subject) ?? 0
                if leftIndex != rightIndex { return leftIndex < rightIndex }
                return lhs.name < rhs.name
            }
    }
}
