import SwiftUI
import ZuoTiJiaCore

@main
struct ZuoTiJiaApp: App {
    @State private var appModel: AppModel

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        let isUITesting = arguments.contains("-uitest-reset")
        let store = AppStore(inMemory: isUITesting)
        let settings = AISettings(isVolatile: isUITesting)
        let model = AppModel(store: store, aiSettings: settings)

        store.bootstrap()
        if arguments.contains("-demo-data") {
            store.completeOnboarding(
                displayName: "同学",
                grade: 7,
                dailyGoalMinutes: 15,
                preferredSubjects: Subject.defaultSelection
            )
            store.loadDemoData()
        } else if arguments.contains("-skip-onboarding") {
            store.completeOnboarding(
                displayName: "同学",
                grade: 7,
                dailyGoalMinutes: 15,
                preferredSubjects: Subject.defaultSelection
            )
        }
        if let index = arguments.firstIndex(of: "-open-tab"), index + 1 < arguments.count {
            switch arguments[index + 1] {
            case "tutor": model.router.selectedTab = .tutor
            case "practice": model.router.selectedTab = .practice
            case "mistakes": model.router.selectedTab = .mistakes
            case "profile": model.router.selectedTab = .profile
            default: model.router.selectedTab = .home
            }
        }
        _appModel = State(initialValue: model)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appModel)
                .environment(appModel.router)
        }
    }
}
