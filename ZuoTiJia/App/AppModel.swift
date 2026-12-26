import Foundation
import Observation
import ZuoTiJiaCore

enum AppTab: Hashable {
    case home
    case tutor
    case practice
    case mistakes
    case profile
}

enum TutorMode: Hashable {
    case single
    case homeworkCheck
}

enum TutorPrefill: Hashable {
    case question(Question)
    case text(String, Subject)
}

struct TutorLaunch: Identifiable, Hashable {
    let id: UUID
    var mode: TutorMode
    var prefill: TutorPrefill?

    init(mode: TutorMode = .single, prefill: TutorPrefill? = nil) {
        self.id = UUID()
        self.mode = mode
        self.prefill = prefill
    }
}

struct HomeworkLaunch: Identifiable, Hashable {
    let id = UUID()
}

struct PracticeItem: Identifiable, Hashable {
    let id: UUID
    let question: Question
    let source: AttemptSource
    let isReview: Bool

    init(id: UUID = UUID(), question: Question, source: AttemptSource, isReview: Bool) {
        self.id = id
        self.question = question
        self.source = source
        self.isReview = isReview
    }
}

struct PracticeLaunch: Identifiable, Hashable {
    enum Mode: Hashable {
        case today
        case review
        case practice
        case subject(Subject)
    }

    let id: UUID
    let title: String
    let items: [PracticeItem]
    let mode: Mode

    init(title: String, items: [PracticeItem], mode: Mode) {
        self.id = UUID()
        self.title = title
        self.items = items
        self.mode = mode
    }
}

enum ActiveFlow: Identifiable, Hashable {
    case tutor(TutorLaunch)
    case homework(HomeworkLaunch)
    case practice(PracticeLaunch)

    var id: String {
        switch self {
        case .tutor(let launch): "tutor-\(launch.id.uuidString)"
        case .homework(let launch): "homework-\(launch.id.uuidString)"
        case .practice(let launch): "practice-\(launch.id.uuidString)"
        }
    }
}

@MainActor
@Observable
final class AppRouter {
    var selectedTab: AppTab = .home
    var activeFlow: ActiveFlow?
}

@MainActor
@Observable
final class AppModel {
    let store: AppStore
    let library: SeedLibrary
    let router: AppRouter
    let aiSettings: AISettings
    let speech: SpeechService

    init(
        store: AppStore,
        aiSettings: AISettings,
        library: SeedLibrary = .bundled,
        router: AppRouter? = nil,
        speech: SpeechService? = nil
    ) {
        self.store = store
        self.library = library
        self.router = router ?? AppRouter()
        self.aiSettings = aiSettings
        self.speech = speech ?? SpeechService()
    }

    var aiConfiguration: AIConfiguration? {
        aiSettings.activeConfiguration
    }

    var aiModeLabel: String {
        aiSettings.modeDescription
    }

    var isAIConnected: Bool {
        aiSettings.isConfigured
    }

    func makeAIProvider() -> (any TutorAIProviding)? {
        guard let configuration = aiSettings.activeConfiguration else { return nil }
        return OpenAICompatibleClient(configuration: configuration)
    }

    // MARK: - Flow launchers

    func startTutor(mode: TutorMode = .single, prefill: TutorPrefill? = nil) {
        router.activeFlow = .tutor(TutorLaunch(mode: mode, prefill: prefill))
    }

    func startTutor(question: Question) {
        router.activeFlow = .tutor(TutorLaunch(mode: .single, prefill: .question(question)))
    }

    func startHomework() {
        router.activeFlow = .homework(HomeworkLaunch())
    }

    func launchTodayPlan(now: Date = .now) {
        let plan = store.dailyPlan(now: now)
        var items: [PracticeItem] = []
        for id in plan.dueReviewIDs {
            guard let entity = store.progress(for: id), let question = entity.question else { continue }
            items.append(PracticeItem(question: question, source: .review, isReview: true))
        }
        for id in plan.practiceQuestionIDs {
            guard let question = library.question(id: id) else { continue }
            items.append(PracticeItem(question: question, source: .practice, isReview: store.progress(for: id) != nil))
        }
        guard !items.isEmpty else { return }
        router.activeFlow = .practice(PracticeLaunch(title: "今日学习", items: items, mode: .today))
    }

    func launchReview(now: Date = .now) {
        let due = store.dueProgress(now: now)
        let items: [PracticeItem] = due.compactMap { entity in
            guard let question = entity.question else { return nil }
            return PracticeItem(question: question, source: .review, isReview: true)
        }
        guard !items.isEmpty else { return }
        router.activeFlow = .practice(PracticeLaunch(title: "错题复习", items: Array(items.prefix(12)), mode: .review))
    }

    func launchPracticeOnly(now: Date = .now) {
        let plan = store.dailyPlan(now: now)
        let items: [PracticeItem] = plan.practiceQuestionIDs.compactMap { id in
            guard let question = library.question(id: id) else { return nil }
            return PracticeItem(question: question, source: .practice, isReview: store.progress(for: id) != nil)
        }
        guard !items.isEmpty else { return }
        router.activeFlow = .practice(PracticeLaunch(title: "专项巩固", items: items, mode: .practice))
    }

    func launchSubjectPractice(_ subject: Subject, now: Date = .now) {
        let grade = store.profileSnapshot.grade
        let candidates = library.practiceQuestions(subject: subject, grade: grade, limit: 8)
        let active = candidates.filter { store.progress(for: $0.id)?.status != .mastered }
        let chosen = Array((active.isEmpty ? candidates : active).prefix(5))
        let items = chosen.map { question in
            PracticeItem(question: question, source: .practice, isReview: store.progress(for: question.id) != nil)
        }
        guard !items.isEmpty else { return }
        router.activeFlow = .practice(PracticeLaunch(title: "\(subject.displayName)专项", items: items, mode: .subject(subject)))
    }

    func launchExtraPractice(now: Date = .now) {
        let plan = store.dailyPlan(now: now)
        if store.dueProgress(now: now).isEmpty == false {
            launchReview(now: now)
        } else {
            launchSubjectPractice(plan.focusSubject, now: now)
        }
    }

    var isTodayPlanComplete: Bool {
        let plan = store.dailyPlan()
        let planned = Set(plan.dueReviewIDs + plan.practiceQuestionIDs)
        guard !planned.isEmpty else { return false }
        let attempted = Set(store.attemptsToday().map(\.questionID))
        return planned.isSubset(of: attempted)
    }

    func loadDemoData(now: Date = .now) {
        store.loadDemoData(now: now, calendar: .current)
    }
}
