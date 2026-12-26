import Foundation
import Observation
import SwiftData
import ZuoTiJiaCore

/// 本地优先的学习数据仓库。所有学习闭环（错题、复习调度、计划、报告）都从这里的同一份事实源推导。
@MainActor
@Observable
final class AppStore {
    @ObservationIgnored private let container: ModelContainer
    @ObservationIgnored private let context: ModelContext
    let library: SeedLibrary

    private(set) var profile: ProfileEntity?
    private(set) var attempts: [AttemptEntity] = []
    private(set) var progress: [ProgressEntity] = []
    private(set) var tasks: [HomeworkTaskEntity] = []
    private(set) var lastError: String?

    init(container: ModelContainer, library: SeedLibrary = .bundled) {
        self.container = container
        self.context = container.mainContext
        self.library = library
    }

    convenience init(inMemory: Bool, library: SeedLibrary = .bundled) {
        self.init(container: Self.makeContainer(inMemory: inMemory), library: library)
    }

    static func makeContainer(inMemory: Bool) -> ModelContainer {
        let schema = Schema([
            ProfileEntity.self,
            AttemptEntity.self,
            ProgressEntity.self,
            HomeworkTaskEntity.self,
            ChatMessageEntity.self
        ])
        if inMemory {
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            do {
                return try ModelContainer(for: schema, configurations: [configuration])
            } catch {
                fatalError("无法创建内存数据存储：\(error)")
            }
        }
        do {
            let configuration = ModelConfiguration(schema: schema)
            return try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            // 极端情况下（例如磁盘不可写）退回内存存储，保证本次学习流程仍可使用。
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            do {
                return try ModelContainer(for: schema, configurations: [fallback])
            } catch {
                fatalError("无法创建数据存储：\(error)")
            }
        }
    }

    // MARK: - Bootstrap

    func bootstrap(now: Date = .now) {
        refresh()
        if profile == nil {
            let entity = ProfileEntity(createdAt: now, updatedAt: now)
            context.insert(entity)
            save()
            refresh()
        }
    }

    func refresh() {
        profile = fetch(ProfileEntity.self)
            .sorted { $0.createdAt < $1.createdAt }
            .first
        attempts = fetch(AttemptEntity.self).sorted { $0.timestamp < $1.timestamp }
        progress = fetch(ProgressEntity.self).sorted { $0.updatedAt > $1.updatedAt }
        tasks = fetch(HomeworkTaskEntity.self).sorted { $0.createdAt < $1.createdAt }
    }

    private func fetch<T: PersistentModel>(_ type: T.Type) -> [T] {
        (try? context.fetch(FetchDescriptor<T>())) ?? []
    }

    private func save() {
        do {
            try context.save()
            lastError = nil
        } catch {
            lastError = "保存失败：\(error.localizedDescription)"
        }
    }

    // MARK: - Profile

    func completeOnboarding(
        displayName: String = "同学",
        grade: Int,
        dailyGoalMinutes: Int,
        preferredSubjects: [Subject],
        now: Date = .now
    ) {
        let entity = profile ?? {
            let created = ProfileEntity(createdAt: now, updatedAt: now)
            context.insert(created)
            return created
        }()
        applyProfile(
            to: entity,
            displayName: displayName,
            grade: grade,
            dailyGoalMinutes: dailyGoalMinutes,
            preferredSubjects: preferredSubjects,
            now: now
        )
        entity.hasCompletedOnboarding = true
        save()
        refresh()
    }

    func updateProfile(
        displayName: String,
        grade: Int,
        dailyGoalMinutes: Int,
        preferredSubjects: [Subject],
        now: Date = .now
    ) {
        guard let entity = profile else { return }
        applyProfile(
            to: entity,
            displayName: displayName,
            grade: grade,
            dailyGoalMinutes: dailyGoalMinutes,
            preferredSubjects: preferredSubjects,
            now: now
        )
        save()
        refresh()
    }

    private func applyProfile(
        to entity: ProfileEntity,
        displayName: String,
        grade: Int,
        dailyGoalMinutes: Int,
        preferredSubjects: [Subject],
        now: Date
    ) {
        let trimmedName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        entity.displayName = trimmedName.isEmpty ? "同学" : String(trimmedName.prefix(16))
        entity.grade = min(max(grade, 1), 12)
        entity.dailyGoalMinutes = min(max(dailyGoalMinutes, 5), 180)
        entity.preferredSubjects = preferredSubjects.isEmpty ? Subject.defaultSelection : preferredSubjects
        entity.updatedAt = now
    }

    var profileSnapshot: ProfileSnapshot {
        profile?.snapshot ?? ProfileSnapshot()
    }

    // MARK: - Core snapshots

    var coreAttempts: [Attempt] { attempts.map(\.core) }
    var coreProgress: [ProgressSummary] { progress.map(\.summary) }

    func attemptsToday(now: Date = .now, calendar: Calendar = .current) -> [Attempt] {
        coreAttempts.filter { calendar.isDate($0.timestamp, inSameDayAs: now) }
    }

    func progress(for questionID: String) -> ProgressEntity? {
        progress.first { $0.id == questionID }
    }

    func attempts(for questionID: String) -> [AttemptEntity] {
        attempts.filter { $0.questionKey == questionID }.sorted { $0.timestamp > $1.timestamp }
    }

    func dueProgress(now: Date = .now, calendar: Calendar = .current) -> [ProgressEntity] {
        progress
            .filter { $0.inMistakeBook && SpacedRepetitionScheduler.isDue(nextReviewAt: $0.nextReviewAt, now: now, calendar: calendar) }
            .sorted { lhs, rhs in
                let left = lhs.nextReviewAt ?? .distantPast
                let right = rhs.nextReviewAt ?? .distantPast
                if left != right { return left < right }
                if lhs.wrongCount != rhs.wrongCount { return lhs.wrongCount > rhs.wrongCount }
                return lhs.id < rhs.id
            }
    }

    func dailyPlan(now: Date = .now, calendar: Calendar = .current) -> DailyPlan {
        DailyPlanBuilder.build(
            profile: profileSnapshot,
            progress: coreProgress,
            attemptsToday: attemptsToday(now: now, calendar: calendar),
            library: library,
            now: now,
            calendar: calendar
        )
    }

    func weeklyReport(now: Date = .now, calendar: Calendar = .current) -> WeeklyReport {
        ReportCalculator.generate(
            attempts: coreAttempts,
            progress: coreProgress,
            dailyGoalMinutes: profileSnapshot.dailyGoalMinutes,
            now: now,
            calendar: calendar
        )
    }

    // MARK: - Learning records

    @discardableResult
    func recordAttempt(
        question: Question,
        isCorrect: Bool,
        skipped: Bool = false,
        usedHints: Int = 0,
        errorType: ErrorType? = nil,
        durationSeconds: Double,
        source: AttemptSource,
        isReview: Bool = false,
        now: Date = .now
    ) -> Attempt {
        let core = Attempt(
            questionID: question.id,
            subject: question.subject,
            isCorrect: isCorrect,
            skipped: skipped,
            usedHints: max(0, usedHints),
            errorType: isCorrect ? nil : errorType,
            durationSeconds: durationSeconds,
            timestamp: now,
            source: source,
            isReview: isReview
        )
        context.insert(AttemptEntity(attempt: core))
        save()
        refresh()
        return core
    }

    /// 将题目收录为错题并重置/推进复习计划。已有错题再次做错时，连续答对次数归零。
    @discardableResult
    func recordMistake(
        question: Question,
        errorType: ErrorType,
        note: String = "",
        now: Date = .now,
        calendar: Calendar = .current
    ) -> ProgressEntity? {
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if let existing = progress(for: question.id) {
            let state = existing.reviewState ?? SpacedRepetitionScheduler.initialMistake(now: now, calendar: calendar)
            let next = SpacedRepetitionScheduler.applyReview(state: state, isCorrect: false, now: now, calendar: calendar)
            existing.questionData = QuestionCodec.encode(question)
            existing.inMistakeBook = true
            existing.wrongCount += 1
            existing.errorTypeRaw = errorType.rawValue
            if !trimmedNote.isEmpty {
                existing.errorNote = String(trimmedNote.prefix(200))
            }
            existing.isAIGenerated = question.isAIGenerated
            existing.lastAttemptAt = now
            existing.apply(state: next, now: now)
            save()
            refresh()
            return existing
        }
        let state = SpacedRepetitionScheduler.initialMistake(now: now, calendar: calendar)
        let entity = ProgressEntity(
            id: question.id,
            questionData: QuestionCodec.encode(question),
            subject: question.subject,
            status: state.status,
            inMistakeBook: true,
            addedAt: now,
            updatedAt: now,
            nextReviewAt: state.nextReviewAt,
            intervalIndex: state.intervalIndex,
            correctStreak: state.correctStreak,
            wrongCount: 1,
            errorType: errorType,
            errorNote: String(trimmedNote.prefix(200)),
            lastAttemptAt: now,
            lastUsedHints: 0,
            isAIGenerated: question.isAIGenerated
        )
        context.insert(entity)
        save()
        refresh()
        return entity
    }

    /// 答对时如果这道题已在错题本中，就推进一次间隔复习；未收录的题只记录作答，不凭空创建错题。
    @discardableResult
    func applyCorrectIfTracked(questionID: String, now: Date = .now, calendar: Calendar = .current) -> MasteryStatus? {
        guard let existing = progress(for: questionID) else { return nil }
        let state = existing.reviewState ?? SpacedRepetitionScheduler.initialMistake(now: existing.addedAt, calendar: calendar)
        let next = SpacedRepetitionScheduler.applyReview(state: state, isCorrect: true, now: now, calendar: calendar)
        existing.apply(state: next, now: now)
        existing.lastAttemptAt = now
        save()
        refresh()
        return next.status
    }

    func setErrorType(progressID: String, errorType: ErrorType, note: String, now: Date = .now) {
        guard let existing = progress(for: progressID) else { return }
        existing.errorTypeRaw = errorType.rawValue
        existing.errorNote = String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(200))
        existing.updatedAt = now
        save()
        refresh()
    }

    func removeProgress(id: String) {
        guard let existing = progress(for: id) else { return }
        context.delete(existing)
        save()
        refresh()
    }

    // MARK: - Homework tasks

    func addTask(title: String, subject: Subject, now: Date = .now) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let task = HomeworkTask(title: String(trimmed.prefix(40)), subject: subject, createdAt: now)
        context.insert(HomeworkTaskEntity(task: task))
        save()
        refresh()
    }

    func toggleTask(id: UUID, now: Date = .now) {
        guard let task = tasks.first(where: { $0.id == id }) else { return }
        task.isDone.toggle()
        task.completedAt = task.isDone ? now : nil
        save()
        refresh()
    }

    func deleteTask(id: UUID) {
        guard let task = tasks.first(where: { $0.id == id }) else { return }
        context.delete(task)
        save()
        refresh()
    }

    // MARK: - Chat

    func messages(for questionKey: String) -> [AIMessage] {
        fetch(ChatMessageEntity.self)
            .filter { $0.questionKey == questionKey }
            .sorted { $0.createdAt < $1.createdAt }
            .map(\.core)
    }

    @discardableResult
    func appendChatMessage(questionKey: String, role: AIMessage.Role, content: String, now: Date = .now) -> AIMessage {
        let message = AIMessage(role: role, content: content)
        context.insert(ChatMessageEntity(id: message.id, questionKey: questionKey, role: role, content: content, createdAt: now))
        save()
        return message
    }

    func clearChat(for questionKey: String) {
        let items = fetch(ChatMessageEntity.self).filter { $0.questionKey == questionKey }
        items.forEach { context.delete($0) }
        save()
    }

    // MARK: - Data management

    /// 清空学习记录（作答、错题、对话、作业清单），保留年级与学习目标。
    func clearLearningData() {
        fetch(AttemptEntity.self).forEach { context.delete($0) }
        fetch(ProgressEntity.self).forEach { context.delete($0) }
        fetch(HomeworkTaskEntity.self).forEach { context.delete($0) }
        fetch(ChatMessageEntity.self).forEach { context.delete($0) }
        save()
        refresh()
    }

    /// 恢复为首次安装状态：清空所有本地数据并回到未完成引导的默认档案。
    func resetAll(now: Date = .now) {
        fetch(AttemptEntity.self).forEach { context.delete($0) }
        fetch(ProgressEntity.self).forEach { context.delete($0) }
        fetch(HomeworkTaskEntity.self).forEach { context.delete($0) }
        fetch(ChatMessageEntity.self).forEach { context.delete($0) }
        fetch(ProfileEntity.self).forEach { context.delete($0) }
        save()
        refresh()
        let fresh = ProfileEntity(createdAt: now, updatedAt: now)
        context.insert(fresh)
        save()
        refresh()
    }

    /// 导出学习数据（不包含 API Key 等凭据）。
    func makeExportData(now: Date = .now) -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let payload = ExportPayload(
            app: "做题家",
            version: 1,
            exportedAt: now,
            profile: profileSnapshot,
            attempts: coreAttempts,
            mistakes: progress.map { entity in
                ExportedMistake(
                    question: entity.question,
                    status: entity.status,
                    errorType: entity.errorType,
                    errorNote: entity.errorNote,
                    addedAt: entity.addedAt,
                    updatedAt: entity.updatedAt,
                    nextReviewAt: entity.nextReviewAt,
                    intervalIndex: entity.intervalIndex,
                    correctStreak: entity.correctStreak,
                    wrongCount: entity.wrongCount
                )
            },
            tasks: tasks.map(\.core),
            chatMessages: fetch(ChatMessageEntity.self)
                .sorted { $0.createdAt < $1.createdAt }
                .map { ExportedChat(questionKey: $0.questionKey, role: $0.role, content: $0.content, createdAt: $0.createdAt) }
        )
        return try? encoder.encode(payload)
    }
}

struct ExportPayload: Codable {
    let app: String
    let version: Int
    let exportedAt: Date
    let profile: ProfileSnapshot
    let attempts: [Attempt]
    let mistakes: [ExportedMistake]
    let tasks: [HomeworkTask]
    let chatMessages: [ExportedChat]
}

struct ExportedMistake: Codable {
    let question: Question?
    let status: MasteryStatus
    let errorType: ErrorType?
    let errorNote: String
    let addedAt: Date
    let updatedAt: Date
    let nextReviewAt: Date?
    let intervalIndex: Int
    let correctStreak: Int
    let wrongCount: Int
}

struct ExportedChat: Codable {
    let questionKey: String
    let role: AIMessage.Role
    let content: String
    let createdAt: Date
}
