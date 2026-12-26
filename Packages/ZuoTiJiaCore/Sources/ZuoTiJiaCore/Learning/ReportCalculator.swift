import Foundation

public struct DailyActivity: Identifiable, Equatable, Sendable {
    public let date: Date
    public let minutes: Int
    public let attempts: Int
    public let correct: Int
    public var id: Date { date }
    public var accuracy: Double { attempts == 0 ? 0 : Double(correct) / Double(attempts) }
}

public struct SubjectStat: Identifiable, Equatable, Sendable {
    public let subject: Subject
    public let attempts: Int
    public let correct: Int
    public let minutes: Int
    public var id: Subject { subject }
    public var accuracy: Double { attempts == 0 ? 0 : Double(correct) / Double(attempts) }
}

public struct ErrorTypeCount: Identifiable, Equatable, Sendable {
    public let errorType: ErrorType
    public let count: Int
    public var id: ErrorType { errorType }
}

public struct KnowledgePointCount: Identifiable, Equatable, Sendable {
    public let name: String
    public let count: Int
    public var id: String { name }
}

/// 近 7 天学习报告：所有内容在本机由学习记录确定性计算，不依赖网络。
public struct WeeklyReport: Equatable, Sendable {
    public let periodStart: Date
    public let periodEnd: Date
    public let totalMinutes: Int
    public let totalAttempts: Int
    public let correctAttempts: Int
    public let accuracy: Double
    public let activeDays: Int
    public let streakDays: Int
    public let dailyGoalMinutes: Int
    public let learningCount: Int
    public let reviewingCount: Int
    public let masteredCount: Int
    public let dailyActivity: [DailyActivity]
    public let subjectStats: [SubjectStat]
    public let errorDistribution: [ErrorTypeCount]
    public let weakKnowledgePoints: [KnowledgePointCount]
    public let insight: String
    public let comparisonText: String
    public let strengths: [String]
    public let suggestions: [String]

    public var totalTracked: Int { learningCount + reviewingCount + masteredCount }
    public var masteryRate: Double { totalTracked == 0 ? 0 : Double(masteredCount) / Double(totalTracked) }
    public var todayMinutes: Int { dailyActivity.last?.minutes ?? 0 }
    public var todayAttempts: Int { dailyActivity.last?.attempts ?? 0 }
    public var accuracyPercent: Int { Int((accuracy * 100).rounded()) }
}

public enum ReportCalculator {
    public static func generate(
        attempts: [Attempt],
        progress: [ProgressSummary],
        dailyGoalMinutes: Int,
        now: Date,
        calendar: Calendar = .current
    ) -> WeeklyReport {
        let today = calendar.startOfDay(for: now)
        let dayStarts: [Date] = (0..<7).reversed().compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: today)
        }
        let windowStart = dayStarts.first ?? today
        let windowEnd = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        let previousStart = calendar.date(byAdding: .day, value: -13, to: today) ?? windowStart
        let previousEnd = windowStart

        let weekly = attempts.filter { $0.timestamp >= windowStart && $0.timestamp < windowEnd }
        let previous = attempts.filter { $0.timestamp >= previousStart && $0.timestamp < previousEnd }

        let dailyActivity = dayStarts.map { day in
            let dayAttempts = weekly.filter { calendar.isDate($0.timestamp, inSameDayAs: day) }
            return DailyActivity(
                date: day,
                minutes: minutes(for: dayAttempts),
                attempts: dayAttempts.count,
                correct: dayAttempts.filter(\.isCorrect).count
            )
        }

        let totalAttempts = weekly.count
        let correctAttempts = weekly.filter(\.isCorrect).count
        let accuracy = totalAttempts == 0 ? 0 : Double(correctAttempts) / Double(totalAttempts)
        let totalMinutes = dailyActivity.reduce(0) { $0 + $1.minutes }
        let activeDays = dailyActivity.filter { $0.attempts > 0 }.count
        let streak = streakDays(from: attempts, now: now, calendar: calendar)

        let learningCount = progress.filter { $0.status == .learning }.count
        let reviewingCount = progress.filter { $0.status == .reviewing }.count
        let masteredCount = progress.filter { $0.status == .mastered }.count

        let subjectStats = makeSubjectStats(weekly)
        let active = progress.filter { $0.status != .mastered }
        let errorDistribution = makeErrorDistribution(active)
        let weakPoints = makeWeakPoints(active)

        let insight = makeInsight(
            totalAttempts: totalAttempts,
            accuracy: accuracy,
            weakPoints: weakPoints,
            activeDays: activeDays
        )
        let comparisonText = makeComparison(
            currentAttempts: totalAttempts,
            previousAttempts: previous.count,
            currentCorrect: correctAttempts,
            previousCorrect: previous.filter(\.isCorrect).count
        )
        let strengths = makeStrengths(
            accuracy: accuracy,
            totalAttempts: totalAttempts,
            activeDays: activeDays,
            masteredCount: masteredCount
        )
        let suggestions = makeSuggestions(
            weakPoints: weakPoints,
            errorDistribution: errorDistribution,
            activeDays: activeDays,
            totalAttempts: totalAttempts
        )

        return WeeklyReport(
            periodStart: windowStart,
            periodEnd: now,
            totalMinutes: totalMinutes,
            totalAttempts: totalAttempts,
            correctAttempts: correctAttempts,
            accuracy: accuracy,
            activeDays: activeDays,
            streakDays: streak,
            dailyGoalMinutes: max(5, dailyGoalMinutes),
            learningCount: learningCount,
            reviewingCount: reviewingCount,
            masteredCount: masteredCount,
            dailyActivity: dailyActivity,
            subjectStats: subjectStats,
            errorDistribution: errorDistribution,
            weakKnowledgePoints: weakPoints,
            insight: insight,
            comparisonText: comparisonText,
            strengths: strengths,
            suggestions: suggestions
        )
    }

    private static func minutes(for attempts: [Attempt]) -> Int {
        guard !attempts.isEmpty else { return 0 }
        let sum = attempts.reduce(0.0) { $0 + $1.durationSeconds } / 60.0
        return max(1, Int(sum.rounded()))
    }

    private static func streakDays(from attempts: [Attempt], now: Date, calendar: Calendar) -> Int {
        guard !attempts.isEmpty else { return 0 }
        let days = Set(attempts.map { calendar.startOfDay(for: $0.timestamp) })
        let today = calendar.startOfDay(for: now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        var cursor: Date
        if days.contains(today) {
            cursor = today
        } else if days.contains(yesterday) {
            cursor = yesterday
        } else {
            return 0
        }
        var count = 0
        while days.contains(cursor) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }

    private static func makeSubjectStats(_ weekly: [Attempt]) -> [SubjectStat] {
        var buckets: [Subject: [Attempt]] = [:]
        for attempt in weekly {
            buckets[attempt.subject, default: []].append(attempt)
        }
        return buckets.map { subject, items in
            SubjectStat(
                subject: subject,
                attempts: items.count,
                correct: items.filter(\.isCorrect).count,
                minutes: minutes(for: items)
            )
        }
        .sorted { lhs, rhs in
            if lhs.attempts != rhs.attempts { return lhs.attempts > rhs.attempts }
            let left = Subject.allCases.firstIndex(of: lhs.subject) ?? 0
            let right = Subject.allCases.firstIndex(of: rhs.subject) ?? 0
            return left < right
        }
    }

    private static func makeErrorDistribution(_ active: [ProgressSummary]) -> [ErrorTypeCount] {
        var counts: [ErrorType: Int] = [:]
        for item in active {
            guard let errorType = item.errorType else { continue }
            counts[errorType, default: 0] += 1
        }
        return counts
            .map { ErrorTypeCount(errorType: $0.key, count: $0.value) }
            .sorted { lhs, rhs in
                if lhs.count != rhs.count { return lhs.count > rhs.count }
                let left = ErrorType.allCases.firstIndex(of: lhs.errorType) ?? 0
                let right = ErrorType.allCases.firstIndex(of: rhs.errorType) ?? 0
                return left < right
            }
    }

    private static func makeWeakPoints(_ active: [ProgressSummary]) -> [KnowledgePointCount] {
        var counts: [String: Int] = [:]
        for item in active {
            for point in item.knowledgePoints where !point.isEmpty {
                counts[point, default: 0] += 1
            }
        }
        return counts
            .map { KnowledgePointCount(name: $0.key, count: $0.value) }
            .sorted { lhs, rhs in
                if lhs.count != rhs.count { return lhs.count > rhs.count }
                return lhs.name < rhs.name
            }
    }

    private static func makeInsight(
        totalAttempts: Int,
        accuracy: Double,
        weakPoints: [KnowledgePointCount],
        activeDays: Int
    ) -> String {
        guard totalAttempts > 0 else {
            return "这 7 天还没有学习记录。先完成一道题，你的学习画像就会开始生长。"
        }
        let percent = Int((accuracy * 100).rounded())
        if let first = weakPoints.first {
            return "「\(first.name)」在错题里出现了 \(first.count) 次，建议接下来优先复习这个知识点，再练几道同类题。"
        }
        if accuracy >= 0.8 {
            return "近 7 天正确率 \(percent)%，状态不错！可以尝试更有挑战的题目，或把复习间隔拉长。"
        }
        if activeDays <= 1 {
            return "别把学习挤在同一天。每天 10 分钟的小步练习，比一次刷很多题更容易记住。"
        }
        return "近 7 天正确率 \(percent)%，别急着刷更多题。先把错题重做一遍，把每一步想清楚。"
    }

    private static func makeComparison(
        currentAttempts: Int,
        previousAttempts: Int,
        currentCorrect: Int,
        previousCorrect: Int
    ) -> String {
        if currentAttempts == 0 && previousAttempts == 0 {
            return "开始第一次练习后，这里会出现你的变化。"
        }
        if previousAttempts == 0 {
            return "这是你的第一个完整学习周，好的开始！"
        }
        if currentAttempts > previousAttempts {
            return "比前 7 天多练了 \(currentAttempts - previousAttempts) 题，保持这个节奏。"
        }
        if currentAttempts < previousAttempts {
            return "比前 7 天少练了 \(previousAttempts - currentAttempts) 题，下周找回一点节奏。"
        }
        let currentRate = currentAttempts == 0 ? 0 : Double(currentCorrect) / Double(currentAttempts)
        let previousRate = previousAttempts == 0 ? 0 : Double(previousCorrect) / Double(previousAttempts)
        if currentRate > previousRate + 0.01 {
            return "练习量和前 7 天持平，正确率在上升。"
        }
        if currentRate < previousRate - 0.01 {
            return "练习量和前 7 天持平，正确率有波动，多回头看看错题。"
        }
        return "练习量和前 7 天持平，保持稳定。"
    }

    private static func makeStrengths(
        accuracy: Double,
        totalAttempts: Int,
        activeDays: Int,
        masteredCount: Int
    ) -> [String] {
        var result: [String] = []
        if totalAttempts > 0 && accuracy >= 0.8 {
            result.append("近 7 天正确率达到 \(Int((accuracy * 100).rounded()))%，基础知识掌握得比较扎实。")
        } else if totalAttempts > 0 && accuracy >= 0.5 {
            result.append("近 7 天正确率 \(Int((accuracy * 100).rounded()))%，一半以上的题目已经能独立做对。")
        }
        if activeDays >= 3 {
            result.append("近 7 天有 \(activeDays) 天在学习，节奏很稳定。")
        }
        if masteredCount > 0 {
            result.append("已经真正掌握 \(masteredCount) 道错题，订正有效果。")
        }
        if result.isEmpty && totalAttempts > 0 {
            result.append("愿意动手练习、把错题留下来，就是很好的开始。")
        }
        return result
    }

    private static func makeSuggestions(
        weakPoints: [KnowledgePointCount],
        errorDistribution: [ErrorTypeCount],
        activeDays: Int,
        totalAttempts: Int
    ) -> [String] {
        var result: [String] = []
        if let first = weakPoints.first {
            result.append("每天花 5 分钟重做「\(first.name)」相关错题，再练 1 道同类题。")
        }
        if let topError = errorDistribution.first {
            result.append("做题时多留意「\(topError.errorType.displayName)」：\(topError.errorType.suggestion)")
        }
        if activeDays < 3 && totalAttempts > 0 {
            result.append("把学习拆成每天 10 分钟，比周末一次补很多题更有效。")
        }
        if result.isEmpty {
            result.append("保持每天一小步，下周可以尝试挑战 1 道新题型。")
        }
        return Array(result.prefix(3))
    }
}
