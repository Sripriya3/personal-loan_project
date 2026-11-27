import SwiftData
import SwiftUI

@main
struct IOUApp: App {
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage(AppConstants.StorageKeys.selectedTheme)
    private var selectedThemeRaw: String = AppThemePreference.system.rawValue

    @State private var container: DependencyContainer
    @State private var coordinator = AppCoordinator()
    @State private var authViewModel: AuthenticationViewModel

    init() {
        let deps = DependencyContainer()
        _container = State(initialValue: deps)
        _authViewModel = State(
            initialValue: AuthenticationViewModel(
                authService: deps.authenticationService,
                keychainService: deps.keychainService
            )
        )
    }

    private var effectiveColorScheme: ColorScheme? {
        if !authViewModel.isUnlocked || authViewModel.isPrivacyShieldVisible {
            return .dark
        }
        switch AppThemePreference(rawValue: selectedThemeRaw) ?? .system {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                if authViewModel.isUnlocked {
                    mainTabView
                        .transition(.opacity)
                } else if !authViewModel.hasDismissedFrontPage {
                    FrontPageView(viewModel: authViewModel)
                        .transition(.opacity)
                } else {
                    LockScreenView(viewModel: authViewModel)
                        .transition(.opacity)
                }

                if authViewModel.isPrivacyShieldVisible {
                    PrivacyShieldOverlay()
                        .transition(.opacity)
                        .zIndex(10)
                }
            }
            .animation(.easeInOut(duration: 0.22), value: authViewModel.isUnlocked)
            .animation(.easeInOut(duration: 0.15), value: authViewModel.isPrivacyShieldVisible)
            .preferredColorScheme(effectiveColorScheme)
            .environment(\.locale, Locale(identifier: "en_IN@numbers=latn"))
            .environment(container)
            .environment(coordinator)
            .environment(authViewModel)
            .modelContainer(container.persistenceService.container)
            .onChange(of: scenePhase) { oldPhase, newPhase in
                authViewModel.handleScenePhaseChange(from: oldPhase, to: newPhase)
            }
        }
    }

    private var mainTabView: some View {
        @Bindable var boundCoordinator = coordinator

        return TabView(selection: $boundCoordinator.selectedTab) {
            NavigationStack(path: $boundCoordinator.dashboardPath) {
                DashboardView()
            }
            .tabItem {
                Label(AppTab.dashboard.title, systemImage: AppTab.dashboard.systemImage)
            }
            .tag(AppTab.dashboard)

            NavigationStack(path: $boundCoordinator.recordsPath) {
                RecordsListView()
            }
            .tabItem {
                Label(AppTab.records.title, systemImage: AppTab.records.systemImage)
            }
            .tag(AppTab.records)

            NavigationStack {
                AddRecordView()
            }
            .tabItem {
                Label(AppTab.add.title, systemImage: AppTab.add.systemImage)
            }
            .tag(AppTab.add)

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label(AppTab.settings.title, systemImage: AppTab.settings.systemImage)
            }
            .tag(AppTab.settings)
        }
        .tint(AppTheme.primaryBlue)
    }
}
