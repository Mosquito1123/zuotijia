import SwiftUI
import ZuoTiJiaCore

struct MainTabView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var router = app.router
        TabView(selection: $router.selectedTab) {
            HomeView()
                .tabItem { Label("今天", systemImage: "house") }
                .tag(AppTab.home)

            TutorLandingView()
                .tabItem { Label("答疑", systemImage: "viewfinder") }
                .tag(AppTab.tutor)

            PracticeHubView()
                .tabItem { Label("练习", systemImage: "checkmark.circle") }
                .tag(AppTab.practice)

            MistakeBookView()
                .tabItem { Label("错题本", systemImage: "book.closed") }
                .tag(AppTab.mistakes)

            ProfileView()
                .tabItem { Label("我的", systemImage: "person.crop.circle") }
                .tag(AppTab.profile)
        }
        .tint(AppTheme.brand)
        .fullScreenCover(item: $router.activeFlow) { flow in
            switch flow {
            case .tutor(let launch):
                TutorFlowView(launch: launch)
            case .homework(let launch):
                HomeworkFlowView(launch: launch)
            case .practice(let launch):
                PracticeSessionView(launch: launch)
            }
        }
    }
}
