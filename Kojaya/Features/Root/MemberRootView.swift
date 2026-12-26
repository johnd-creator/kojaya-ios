import SwiftUI

/// Root navigation shell connecting login, server-verified session checks, member home,
/// and all read-only member screens across both offline simulation and live QA mode.
///
/// Clears navigation state and cached feature data immediately whenever the active
/// session ends or switches accounts so no previous account data remains visible.
struct MemberRootView: View {
    private let runtimeMode: AppRuntimeMode
    @StateObject private var sessionController: MemberSessionController
    @StateObject private var featureStore: MemberFeatureStore
    @State private var navigationPath: [MemberHomeDestination] = []
    @State private var showingMemberCard = false
    @State private var didAttemptInitialRestore = false

    private let loginServiceFactory: (SimulatedLoginScenario) -> any LoginService
    private let showsSimulationPicker: Bool

    init(runtimeMode: AppRuntimeMode = .simulation) {
        self.runtimeMode = runtimeMode

        let tokenStore: any TokenStore
        let sessionService: any SessionService
        let dataService: any MemberDataService
        let factory: (SimulatedLoginScenario) -> any LoginService
        let showPicker: Bool

        switch runtimeMode {
        case .qa(let environment):
            #if canImport(Security)
            tokenStore = KeychainTokenStore()
            #else
            tokenStore = InMemoryTokenStore()
            #endif
            sessionService = URLSessionSessionService(environment: environment)
            dataService = URLSessionMemberDataService(environment: environment)
            let sharedTokenStore = tokenStore
            factory = { _ in
                URLSessionLoginService(
                    environment: environment,
                    tokenStore: sharedTokenStore
                )
            }
            showPicker = false

        case .simulation, .invalidQAConfiguration:
            tokenStore = InMemoryTokenStore()
            sessionService = SimulatedSessionService()
            dataService = SimulatedMemberDataService()
            let sharedTokenStore = tokenStore
            factory = { scenario in
                SimulatedMemberFixtures.makeLoginService(
                    scenario: scenario,
                    tokenStore: sharedTokenStore
                )
            }
            showPicker = true
        }

        let controller = MemberSessionController(
            tokenStore: tokenStore,
            sessionService: sessionService,
            memberDataService: dataService
        )
        let store = MemberFeatureStore(
            dataService: dataService,
            tokenProvider: { [weak controller] in
                controller?.activeToken()
            },
            onUnauthorized: { [weak controller] in
                controller?.expireSession()
            }
        )

        _sessionController = StateObject(wrappedValue: controller)
        _featureStore = StateObject(wrappedValue: store)
        self.loginServiceFactory = factory
        self.showsSimulationPicker = showPicker
    }

    var body: some View {
        Group {
            if case .invalidQAConfiguration = runtimeMode {
                ContentUnavailableView {
                    Label("Konfigurasi QA tidak valid", systemImage: "exclamationmark.shield")
                } description: {
                    Text("Host QA harus menggunakan HTTPS dan berada dalam daftar host QA yang diizinkan.")
                }
            } else {
                sessionSwitchView
            }
        }
        .task {
            guard !didAttemptInitialRestore else { return }
            didAttemptInitialRestore = true
            if case .qa = runtimeMode {
                await sessionController.restoreSession()
            }
        }
        .onChange(of: sessionController.status) { _, newStatus in
            if case .active = newStatus {
                return
            }
            featureStore.reset()
            navigationPath = []
            showingMemberCard = false
        }
    }

    @ViewBuilder
    private var sessionSwitchView: some View {
        switch sessionController.status {
        case .signedOut:
            loginView(notice: sessionController.lastLogoutNotice)

        case .expired(let message):
            loginView(notice: message)

        case .checking:
            VStack(spacing: 12) {
                ProgressView()
                Text("Memverifikasi sesi...")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))

        case .offline(let message):
            ContentUnavailableView {
                Label("Tidak ada koneksi", systemImage: "wifi.slash")
            } description: {
                Text(message)
            } actions: {
                Button("Coba lagi") {
                    Task { await sessionController.restoreSession() }
                }
                .buttonStyle(.borderedProminent)
                .tint(KojayaBrandColor.primaryGreen)

                Button("Keluar", role: .destructive) {
                    logout()
                }
            }

        case .restricted(_, let reason):
            ContentUnavailableView {
                Label("Akses terbatas", systemImage: "lock.shield")
            } description: {
                Text(reason)
            } actions: {
                Button("Periksa ulang") {
                    Task { await sessionController.restoreSession() }
                }
                .buttonStyle(.bordered)

                Button("Keluar", role: .destructive) {
                    logout()
                }
            }

        case .active(let snapshot):
            activeShell(snapshot: snapshot)
        }
    }

    private func loginView(notice: String?) -> some View {
        MemberLoginView(
            service: loginServiceFactory(.success),
            environmentBadge: runtimeMode.environmentBadge,
            showsSimulationPicker: showsSimulationPicker,
            loginNotice: notice,
            makeScenarioService: showsSimulationPicker ? loginServiceFactory : nil,
            onAuthenticated: { response in
                featureStore.reset()
                navigationPath = []
                showingMemberCard = false
                sessionController.didAuthenticate(with: response)
            }
        )
    }

    @ViewBuilder
    private func activeShell(snapshot: SessionSnapshot) -> some View {
        let routing = MemberHomePolicy.resolve(snapshot: snapshot)
        switch routing {
        case .onboarding(let step):
            MemberHomeView(
                state: .onboarding(step: step),
                onRetry: { Task { await sessionController.restoreSession() } },
                onNavigate: { _ in }
            )
            .safeAreaInset(edge: .bottom) {
                Button("Keluar dari akun", role: .destructive, action: logout)
                    .padding()
            }

        case .restricted(let reason):
            MemberHomeView(
                state: .restricted(reason),
                onRetry: { Task { await sessionController.restoreSession() } },
                onNavigate: { _ in }
            )
            .safeAreaInset(edge: .bottom) {
                Button("Keluar dari akun", role: .destructive, action: logout)
                    .padding()
            }

        case .dashboard(let actions):
            NavigationStack(path: $navigationPath) {
                MemberHomeView(
                    state: featureStore.homeState,
                    onRetry: {
                        Task { await featureStore.loadHome(snapshot: snapshot, actions: actions) }
                    },
                    onNavigate: { destination in
                        navigationPath.append(destination)
                    }
                )
                .navigationTitle(runtimeMode.environmentBadge ?? "Beranda")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Keluar", role: .destructive, action: logout)
                            .accessibilityLabel("Keluar dari akun")
                    }
                }
                .task(id: snapshot.user.id) {
                    await featureStore.loadHome(snapshot: snapshot, actions: actions)
                }
                .navigationDestination(for: MemberHomeDestination.self) { destination in
                    destinationView(for: destination, snapshot: snapshot)
                }
                .sheet(isPresented: $showingMemberCard) {
                    NavigationStack {
                        MemberCardView(
                            memberName: memberCardName(fallback: snapshot.user.name),
                            memberNumber: memberCardNumber,
                            statusLabel: memberCardStatus,
                            organizationName: memberCardOrganization,
                            joinedAt: memberCardJoinedAt
                        )
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Tutup") {
                                    showingMemberCard = false
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func destinationView(
        for destination: MemberHomeDestination,
        snapshot: SessionSnapshot
    ) -> some View {
        switch destination {
        case .savings:
            HistoryScreen(page: featureStore.historyPages[.savings], load: featureStore.loadSavings) { retry in
                MemberSavingsView(state: featureStore.savingsState, onRetry: retry)
            }

        case .dues:
            HistoryScreen(page: featureStore.historyPages[.dues], load: featureStore.loadDues) { retry in
                MemberDuesView(state: featureStore.duesState, onRetry: retry)
            }

        case .payments:
            HistoryScreen(page: featureStore.historyPages[.payments], load: featureStore.loadPayments) { retry in
                MemberPaymentsView(state: featureStore.paymentsState, onRetry: retry)
            }

        case .loans:
            HistoryScreen(page: featureStore.historyPages[.loans], load: featureStore.loadLoans) { retry in
                MemberLoansView(state: featureStore.loansState, onRetry: retry)
            }

        case .points:
            HistoryScreen(page: featureStore.historyPages[.points], load: featureStore.loadPoints) { retry in
                MemberPointsView(state: featureStore.pointsState, onRetry: retry)
            }

        case .transactions:
            HistoryScreen(page: featureStore.historyPages[.transactions], load: featureStore.loadTransactions) { retry in
                MemberTransactionsView(state: featureStore.transactionsState, onRetry: retry)
            }

        case .store:
            MemberStoreView(
                state: featureStore.storeState,
                onRetry: { Task { await featureStore.loadStore() } }
            )
            .task(id: snapshot.user.id) {
                await featureStore.loadStore()
            }

        case .storeCredit:
            MemberStoreCreditView(
                state: featureStore.storeCreditState,
                onRetry: { Task { await featureStore.loadStoreCredit() } }
            )
            .task(id: snapshot.user.id) {
                await featureStore.loadStoreCredit()
            }

        case .coffee:
            MemberCoffeeView(
                state: featureStore.coffeeState,
                onRetry: { Task { await featureStore.loadCoffee() } }
            )
            .task(id: snapshot.user.id) {
                await featureStore.loadCoffee()
            }

        case .notifications:
            HistoryScreen(page: featureStore.historyPages[.notifications], load: featureStore.loadNotifications) { retry in
                MemberNotificationsView(state: featureStore.notificationsState, onRetry: retry)
            }

        case .profile:
            MemberProfileView(
                state: featureStore.profileState,
                onRetry: { Task { await featureStore.loadProfile() } },
                onOpenMemberCard: {
                    showingMemberCard = true
                },
                onLogout: logout
            )
            .task(id: snapshot.user.id) {
                await featureStore.loadProfile()
            }
        }
    }

    private func memberCardName(fallback: String) -> String {
        if case .ready(let bundle) = featureStore.profileState {
            return bundle.member?.name ?? bundle.user?.name ?? fallback
        }
        return fallback
    }

    private var memberCardNumber: String {
        if case .ready(let bundle) = featureStore.profileState {
            return bundle.member?.memberNo ?? "-"
        }
        return "-"
    }

    private var memberCardStatus: String {
        if case .ready(let bundle) = featureStore.profileState {
            return bundle.member?.status ?? "-"
        }
        return "-"
    }

    private var memberCardOrganization: String? {
        if case .ready(let bundle) = featureStore.profileState {
            return bundle.member?.organization?.name
        }
        return nil
    }

    private var memberCardJoinedAt: String? {
        if case .ready(let bundle) = featureStore.profileState {
            return bundle.member?.joinedAt
        }
        return nil
    }

    private func logout() {
        featureStore.reset()
        navigationPath = []
        showingMemberCard = false
        Task {
            await sessionController.logout()
        }
    }
}

#Preview {
    MemberRootView(runtimeMode: .simulation)
}
