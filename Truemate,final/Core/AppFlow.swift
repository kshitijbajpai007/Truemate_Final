import SwiftUI

enum AppFlow: Equatable {
    case listings
    case flatmates
}

enum AppStage: Equatable {
    case auth
    case onboarding
    case quiz(AppFlow)
    case profileSetup(AppFlow)
    case main(AppFlow)
}

struct RootView: View {

    @Environment(AppDataStore.self) private var store
    @State private var stage: AppStage = .auth

    private func routeAuthenticatedUser() {
        guard store.isAuthenticated else { return }
        stage = store.authenticatedStartupStage
    }

    var body: some View {
        Group {
            switch stage {
            case .auth:
                AuthLandingView(
                    onAuthenticated: {
                        routeAuthenticatedUser()
                    },
                    onGuest: {
                        store.isGuestUser = true
                        stage = .main(.listings)
                    }
                )

            case .onboarding:
                OnboardingChoiceView { flow in
                    store.savePreferredAppFlow(flow)
                    stage = .quiz(flow)
                }

            case .quiz(let flow):
                PersonalityQuizView {
                    stage = .profileSetup(flow)
                }

            case .profileSetup(let flow):
                if flow == .listings {
                    ProfileSetupView2 {
                        Task {
                            await store.completeOnboardingAndSaveProfile()
                            await MainActor.run {
                                stage = .main(flow)
                            }
                        }
                    }
                } else {
                    ProfileSetupView {
                        Task {
                            await store.completeOnboardingAndSaveProfile()
                            await MainActor.run {
                                stage = .main(flow)
                            }
                        }
                    }
                }

            case .main(let flow):
                MainTabView(flow: flow)
            }
        }
        .task {
            if store.isAuthenticated {
                routeAuthenticatedUser()
            }
        }
        .onChange(of: store.isAuthenticated) { _, isAuthenticated in
            if isAuthenticated {
                routeAuthenticatedUser()
            }
        }
        .onChange(of: store.hasLoadedProfile) { _, hasLoadedProfile in
            if hasLoadedProfile, store.isAuthenticated, stage == .auth {
                routeAuthenticatedUser()
            }
        }
        .onChange(of: store.shouldShowSignIn) { _, shouldShowSignIn in
            if shouldShowSignIn {
                store.shouldShowSignIn = false
                store.isGuestUser = false
                store.resetProfile()
                stage = .auth
            }
        }
        .onChange(of: store.isAuthenticated) { _, isAuthenticated in
            if !isAuthenticated {
                stage = .auth
            }
        }
    }
}

struct MainTabView: View {

    var flow: AppFlow

    var body: some View {
        TabView {
            NavigationStack {
                if flow == .listings {
                    ListingsHomeView()
                } else {
                    FlatmatesHomeView()
                }
            }
            .tabItem {
                Image(systemName: "person.2.fill")
                Text("Matches")
            }

            NavigationStack {
                ChatsListView()
            }
            .tabItem {
                Image(systemName: "bubble.left")
                Text("Chats")
            }

            NavigationStack {
                ProfileView2()
            }
            .tabItem {
                Image(systemName: "person.crop.circle.fill")
                Text("Profile")
            }
        }
    }
}
