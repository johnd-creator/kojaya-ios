import SwiftUI

/// Root navigation shell connecting login, session checks, member home, and all
/// read-only P06A-P06D screens in offline simulation mode by default.
///
/// Clears navigation state immediately whenever the active session ends so old
/// account screens can never remain visible after logout or account switch.
struct MemberRootView: View {
    @StateObject private var sessionController: MemberSessionController
    @State private var navigationPath: [MemberHomeDestination] = []
    @State private var showingMemberCard = false

    init(
        tokenStore: any TokenStore = InMemoryTokenStore(),
        sessionService: any SessionService = SimulatedSessionService()
    ) {
        _sessionController = StateObject(
            wrappedValue: MemberSessionController(
                tokenStore: tokenStore,
                sessionService: sessionService
            )
        )
    }

    var body: some View {
        Group {
            switch sessionController.status {
            case .signedOut:
                MemberLoginView(
                    service: SimulatedMemberFixtures.makeLoginService(),
                    loginNotice: sessionController.lastLogoutNotice,
                    makeScenarioService: { scenario in
                        SimulatedMemberFixtures.makeLoginService(scenario: scenario)
                    },
                    onAuthenticated: { response in
                        navigationPath = []
                        showingMemberCard = false
                        sessionController.didAuthenticate(with: response)
                    }
                )

            case .expired(let message):
                MemberLoginView(
                    service: SimulatedMemberFixtures.makeLoginService(),
                    loginNotice: message,
                    makeScenarioService: { scenario in
                        SimulatedMemberFixtures.makeLoginService(scenario: scenario)
                    },
                    onAuthenticated: { response in
                        navigationPath = []
                        showingMemberCard = false
                        sessionController.didAuthenticate(with: response)
                    }
                )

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
        .onChange(of: sessionController.status) { _, newStatus in
            if case .active = newStatus {
                return
            }
            navigationPath = []
            showingMemberCard = false
        }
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
                    state: .ready(
                        summary: SimulatedMemberFixtures.homeSummary(for: snapshot),
                        actions: actions
                    ),
                    onRetry: {},
                    onNavigate: { destination in
                        navigationPath.append(destination)
                    }
                )
                .navigationTitle("Beranda")
                .navigationBarTitleDisplayMode(.inline)
                .navigationDestination(for: MemberHomeDestination.self) { destination in
                    destinationView(for: destination, snapshot: snapshot)
                }
                .sheet(isPresented: $showingMemberCard) {
                    NavigationStack {
                        MemberCardView(
                            memberName: snapshot.user.name,
                            memberNumber: "KJ-DEMO-001",
                            statusLabel: "Aktif · Simulasi",
                            organizationName: "Koperasi Jaya Bersama",
                            joinedAt: "2025-01-10"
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
            MemberSavingsView(
                state: .ready(
                    summary: SimulatedMemberFixtures.savingsSummary,
                    entries: SimulatedMemberFixtures.savingsEntries
                ),
                onRetry: {}
            )

        case .dues, .payments:
            MemberDuesView(
                state: .ready(invoices: SimulatedMemberFixtures.duesInvoices),
                onRetry: {}
            )

        case .loans:
            MemberLoansView(
                state: .ready(loans: SimulatedMemberFixtures.loans),
                onRetry: {}
            )

        case .points:
            MemberPointsView(
                state: .ready(
                    balance: SimulatedMemberFixtures.pointsBalance,
                    history: SimulatedMemberFixtures.pointHistory
                ),
                onRetry: {}
            )

        case .transactions:
            MemberTransactionsView(
                state: .ready(
                    summary: SimulatedMemberFixtures.transactionsSummary,
                    transactions: SimulatedMemberFixtures.transactions
                ),
                onRetry: {}
            )

        case .store:
            MemberStoreView(
                state: .ready(items: SimulatedMemberFixtures.storeItems),
                onRetry: {}
            )

        case .storeCredit:
            MemberStoreCreditView(
                state: .ready(account: SimulatedMemberFixtures.storeCreditAccount),
                onRetry: {}
            )

        case .coffee:
            MemberCoffeeView(
                state: .ready(items: SimulatedMemberFixtures.coffeeItems),
                onRetry: {}
            )

        case .notifications:
            MemberNotificationsView(
                state: .ready(items: SimulatedMemberFixtures.notifications),
                onRetry: {}
            )

        case .profile:
            MemberProfileView(
                state: .ready(bundle: SimulatedMemberFixtures.profileBundle(for: snapshot.user)),
                onRetry: {},
                onOpenMemberCard: {
                    showingMemberCard = true
                },
                onLogout: logout
            )
        }
    }

    private func logout() {
        navigationPath = []
        showingMemberCard = false
        Task {
            await sessionController.logout()
        }
    }
}

#Preview {
    MemberRootView()
}
