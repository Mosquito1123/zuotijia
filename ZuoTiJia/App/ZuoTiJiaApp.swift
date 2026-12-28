import SwiftUI
import ZuoTiJiaCore

@main
struct ZuoTiJiaApp: App {
    @State private var appModel: AppModel

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        let environment = ProcessInfo.processInfo.environment

        let isInMemoryReset = arguments.contains("-uitest-reset")
        let isDiskReset = arguments.contains("-uitest-disk-reset")
        let isDiskReuse = arguments.contains("-uitest-disk")
        let isUITesting = isInMemoryReset || isDiskReset || isDiskReuse

        // 普通启动与 -uitest-disk* 使用磁盘存储；-uitest-reset 使用内存存储，保证既有 UI 测试隔离且快速。
        let store = AppStore(inMemory: isInMemoryReset)
        let settings = AISettings(isVolatile: isUITesting)
        let model = AppModel(store: store, aiSettings: settings)

        store.bootstrap()
        if isDiskReset {
            store.resetAll()
        }
        if isInMemoryReset || isDiskReset {
            // UI 测试从确定的提醒设置开始；不影响普通启动的用户设置。
            let defaults = UserDefaults.standard
            defaults.removeObject(forKey: "reminder.enabled")
            defaults.removeObject(forKey: "reminder.hour")
            defaults.removeObject(forKey: "reminder.minute")
        }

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

        #if DEBUG
        // 仅 Debug + UI 测试使用：从环境变量注入 AI 配置（不写入 Keychain，不影响普通启动）。
        if isUITesting {
            if let baseURL = environment["UITEST_AI_BASE_URL"], !baseURL.isEmpty {
                settings.apply(
                    provider: .custom,
                    baseURLString: baseURL,
                    model: environment["UITEST_AI_MODEL"] ?? "mock-tutor",
                    apiKey: environment["UITEST_AI_API_KEY"] ?? ""
                )
            } else if let key = environment["DEEPSEEK_API_KEY"], !key.isEmpty {
                settings.apply(
                    provider: .deepseek,
                    baseURLString: environment["DEEPSEEK_BASE_URL"] ?? AIConfiguration.deepSeekBaseURL.absoluteString,
                    model: environment["DEEPSEEK_MODEL"] ?? AIConfiguration.deepSeekModel,
                    apiKey: key
                )
            }
        }
        #endif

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
