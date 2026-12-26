import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var app

    private var hasCompletedOnboarding: Bool {
        app.store.profile?.hasCompletedOnboarding == true
    }

    var body: some View {
        Group {
            if hasCompletedOnboarding {
                MainTabView()
                    .transition(.opacity)
            } else {
                OnboardingView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.28), value: hasCompletedOnboarding)
        .tint(AppTheme.brand)
    }
}
