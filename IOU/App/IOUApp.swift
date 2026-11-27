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
                if newPhase == .active {
                    container.refreshRecords()
                    container.syncDueDateMonitoring()
                }
            }
            .onChange(of: authViewModel.isUnlocked) { _, unlocked in
                if unlocked {
                    container.syncDueDateMonitoring()
                }
            }
        }
    }

    private var mainTabView: some View {
        @Bindable var boundCoordinator = coordinator

        return TabView(selection: $boundCoordinator.selectedTab) {
            NavigationStack(path: $boundCoordinator.homePath) {
                DashboardView()
            }
            .tabItem {
                Label(AppTab.home.title, systemImage: AppTab.home.systemImage)
            }
            .tag(AppTab.home)

            NavigationStack(path: $boundCoordinator.peoplePath) {
                PeopleListView()
            }
            .tabItem {
                Label(AppTab.people.title, systemImage: AppTab.people.systemImage)
            }
            .tag(AppTab.people)

            NavigationStack(path: $boundCoordinator.transactionsPath) {
                RecordsListView()
            }
            .tabItem {
                Label(AppTab.transactions.title, systemImage: AppTab.transactions.systemImage)
            }
            .tag(AppTab.transactions)

            NavigationStack {
                RewardsDashboardView()
            }
            .tabItem {
                Label(AppTab.rewards.title, systemImage: AppTab.rewards.systemImage)
            }
            .tag(AppTab.rewards)

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label(AppTab.profile.title, systemImage: AppTab.profile.systemImage)
            }
            .tag(AppTab.profile)
        }
        .tint(AppTheme.primaryBlue)
        .sheet(item: $boundCoordinator.addRecordSheet) { sheetContext in
            AddRecordView(
                initialType: sheetContext.initialType,
                initialPersonName: sheetContext.initialPersonName,
                isPresentedAsSheet: true
            )
        }
        .sheet(isPresented: $boundCoordinator.showQuickRepaymentSheet) {
            QuickRepaymentPickerSheet()
        }
        .sheet(isPresented: $boundCoordinator.showAddPersonSheet) {
            AddPersonView()
        }
    }
}
