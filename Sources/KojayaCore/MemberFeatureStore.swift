import Combine
import Foundation

/// Loads all read-only member views through `MemberDataService` (either QA or simulation),
/// guards against stale responses across account switches, and wipes all cached state on reset.
@MainActor
final class MemberFeatureStore: ObservableObject {
    @Published private(set) var homeState: MemberHomeState = .loading
    @Published private(set) var savingsState: MemberSavingsState = .loading
    @Published private(set) var duesState: MemberDuesState = .loading
    @Published private(set) var paymentsState: MemberPaymentsState = .loading
    @Published private(set) var loansState: MemberLoansState = .loading
    @Published private(set) var pointsState: MemberPointsState = .loading
    @Published private(set) var transactionsState: MemberTransactionsState = .loading
    @Published private(set) var storeState: MemberCatalogState = .loading
    @Published private(set) var storeCreditState: MemberStoreCreditState = .loading
    @Published private(set) var coffeeState: MemberCatalogState = .loading
    @Published private(set) var profileState: MemberProfileState = .loading
    @Published private(set) var notificationsState: MemberNotificationsState = .loading

    private let dataService: any MemberDataService
    private let tokenProvider: () -> String?
    private let onUnauthorized: () -> Void
    @Published private(set) var historyPages: [MemberHomeDestination: HistoryPage] = [:]
    private var epoch = 0

    init(
        dataService: any MemberDataService,
        tokenProvider: @escaping () -> String?,
        onUnauthorized: @escaping () -> Void
    ) {
        self.dataService = dataService
        self.tokenProvider = tokenProvider
        self.onUnauthorized = onUnauthorized
    }

    /// Wipes every cached screen state immediately on logout, expiry, or account switch.
    func reset() {
        epoch += 1
        historyPages.removeAll()
        homeState = .loading
        savingsState = .loading
        duesState = .loading
        paymentsState = .loading
        loansState = .loading
        pointsState = .loading
        transactionsState = .loading
        storeState = .loading
        storeCreditState = .loading
        coffeeState = .loading
        profileState = .loading
        notificationsState = .loading
    }

    func loadHome(snapshot: SessionSnapshot, actions: [HomeQuickAction]) async {
        guard let token = validToken() else { return }
        let currentEpoch = epoch
        homeState = .loading

        do {
            let response = try await dataService.fetchDashboard(token: token)
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            let experience = MemberLifecycleExperience.resolve(
                memberStatus: response.data.member?.status,
                validationStatus: response.data.member?.validationStatus
            )
            guard experience == .active else {
                if experience.isOnboarding {
                    homeState = .onboarding(step: experience.defaultOnboardingStep)
                } else {
                    homeState = .restricted("Status keanggotaan tidak aktif atau dibatasi.")
                }
                return
            }
            guard let summary = response.data.summary else {
                homeState = .empty
                return
            }
            let memberName = response.data.member?.name ?? snapshot.user.name
            homeState = .ready(
                summary: MemberHomeSummary(
                    memberName: memberName,
                    memberStatusLabel: "Anggota Aktif",
                    savingsBalance: summary.savingsBalance,
                    loanOutstanding: summary.loanOutstanding,
                    pointsBalance: summary.pointsBalance,
                    pendingInvoices: summary.pendingInvoices,
                    unreadNotifications: summary.unreadNotifications
                ),
                actions: actions
            )
        } catch let error as MemberDataError {
            handleError(error, epoch: currentEpoch) { homeState = $0 }
        } catch is CancellationError {
            return
        } catch {
            guard currentEpoch == epoch else { return }
            homeState = .failed(MemberDataError.unavailable.userMessage)
        }
    }

    func loadSavings(number: Int = 1) async {
        guard let token = validToken() else { return }
        historyPages[.savings] = nil
        let currentEpoch = epoch
        savingsState = .loading

        do {
            let summaryResponse = try await dataService.fetchSavingsSummary(token: token)
            let ledgerPage = try await dataService.fetchSavingsLedger(token: token, page: number)
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            historyPages[.savings] = try HistoryPage(
                requested: number, current: ledgerPage.currentPage, last: ledgerPage.lastPage
            )
            savingsState = .ready(summary: summaryResponse.data, entries: ledgerPage.data)
        } catch let error as MemberDataError {
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            if error == .unauthorized { onUnauthorized(); return }
            savingsState = error == .forbidden ? .restricted(error.userMessage) : .failed(error.userMessage)
        } catch is CancellationError {
            return
        } catch {
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            savingsState = .failed(MemberDataError.unavailable.userMessage)
        }
    }

    func loadDues(number: Int = 1) async {
        guard let token = validToken() else { return }
        historyPages[.dues] = nil
        let currentEpoch = epoch
        duesState = .loading

        do {
            let page = try await dataService.fetchDuesInvoices(token: token, page: number)
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            historyPages[.dues] = try HistoryPage(
                requested: number, current: page.currentPage, last: page.lastPage
            )
            duesState = page.data.isEmpty ? .empty : .ready(invoices: page.data)
        } catch let error as MemberDataError {
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            if error == .unauthorized { onUnauthorized(); return }
            duesState = error == .forbidden ? .restricted(error.userMessage) : .failed(error.userMessage)
        } catch is CancellationError {
            return
        } catch {
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            duesState = .failed(MemberDataError.unavailable.userMessage)
        }
    }

    func loadPayments(number: Int = 1) async {
        guard let token = validToken() else { return }
        historyPages[.payments] = nil
        let currentEpoch = epoch
        paymentsState = .loading

        do {
            let page = try await dataService.fetchPayments(token: token, page: number)
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            historyPages[.payments] = try HistoryPage(
                requested: number, current: page.currentPage, last: page.lastPage
            )
            paymentsState = page.data.isEmpty ? .empty : .ready(payments: page.data)
        } catch let error as MemberDataError {
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            if error == .unauthorized { onUnauthorized(); return }
            paymentsState = error == .forbidden ? .restricted(error.userMessage) : .failed(error.userMessage)
        } catch is CancellationError {
            return
        } catch {
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            paymentsState = .failed(MemberDataError.unavailable.userMessage)
        }
    }

    func loadLoans(number: Int = 1) async {
        guard let token = validToken() else { return }
        historyPages[.loans] = nil
        let currentEpoch = epoch
        loansState = .loading

        do {
            let page = try await dataService.fetchLoans(token: token, page: number)
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            historyPages[.loans] = try HistoryPage(
                requested: number, current: page.currentPage, last: page.lastPage
            )
            loansState = page.data.isEmpty ? .empty : .ready(loans: page.data)
        } catch let error as MemberDataError {
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            if error == .unauthorized { onUnauthorized(); return }
            loansState = error == .forbidden ? .restricted(error.userMessage) : .failed(error.userMessage)
        } catch is CancellationError {
            return
        } catch {
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            loansState = .failed(MemberDataError.unavailable.userMessage)
        }
    }

    func loadPoints(number: Int = 1) async {
        guard let token = validToken() else { return }
        historyPages[.points] = nil
        let currentEpoch = epoch
        pointsState = .loading

        do {
            let balance = try await dataService.fetchPointsBalance(token: token)
            let history = try await dataService.fetchPointsHistory(token: token, page: number)
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            historyPages[.points] = try HistoryPage(
                requested: number, current: history.currentPage, last: history.lastPage
            )
            pointsState = .ready(balance: balance.data, history: history.data)
        } catch let error as MemberDataError {
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            if error == .unauthorized { onUnauthorized(); return }
            pointsState = error == .forbidden ? .restricted(error.userMessage) : .failed(error.userMessage)
        } catch is CancellationError {
            return
        } catch {
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            pointsState = .failed(MemberDataError.unavailable.userMessage)
        }
    }

    func loadTransactions(number: Int = 1) async {
        guard let token = validToken() else { return }
        historyPages[.transactions] = nil
        let currentEpoch = epoch
        transactionsState = .loading

        do {
            let response = try await dataService.fetchUnifiedTransactions(token: token, page: number)
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            historyPages[.transactions] = try HistoryPage(
                requested: number, current: response.meta?.currentPage ?? 1, last: response.meta?.lastPage ?? 1
            )
            transactionsState = response.data.isEmpty
                ? .empty
                : .ready(summary: response.summary, transactions: response.data)
        } catch let error as MemberDataError {
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            if error == .unauthorized { onUnauthorized(); return }
            transactionsState = error == .forbidden ? .restricted(error.userMessage) : .failed(error.userMessage)
        } catch is CancellationError {
            return
        } catch {
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            transactionsState = .failed(MemberDataError.unavailable.userMessage)
        }
    }

    func loadStore() async {
        guard let token = validToken() else { return }
        let currentEpoch = epoch
        storeState = .loading

        do {
            let response = try await dataService.fetchStoreCatalog(token: token)
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            storeState = response.data.items.isEmpty ? .empty : .ready(items: response.data.items)
        } catch let error as MemberDataError {
            guard currentEpoch == epoch else { return }
            if error == .unauthorized { onUnauthorized(); return }
            storeState = error == .forbidden ? .restricted(error.userMessage) : .failed(error.userMessage)
        } catch is CancellationError {
            return
        } catch {
            guard currentEpoch == epoch else { return }
            storeState = .failed(MemberDataError.unavailable.userMessage)
        }
    }

    func loadStoreCredit() async {
        guard let token = validToken() else { return }
        let currentEpoch = epoch
        storeCreditState = .loading

        do {
            let response = try await dataService.fetchStoreAccountSummary(token: token)
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            storeCreditState = .ready(account: response.data)
        } catch let error as MemberDataError {
            guard currentEpoch == epoch else { return }
            if error == .unauthorized { onUnauthorized(); return }
            storeCreditState = error == .forbidden ? .restricted(error.userMessage) : .failed(error.userMessage)
        } catch is CancellationError {
            return
        } catch {
            guard currentEpoch == epoch else { return }
            storeCreditState = .failed(MemberDataError.unavailable.userMessage)
        }
    }

    func loadCoffee() async {
        guard let token = validToken() else { return }
        let currentEpoch = epoch
        coffeeState = .loading

        do {
            let response = try await dataService.fetchCoffeeMenu(token: token)
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            coffeeState = response.data.items.isEmpty ? .empty : .ready(items: response.data.items)
        } catch let error as MemberDataError {
            guard currentEpoch == epoch else { return }
            if error == .unauthorized { onUnauthorized(); return }
            coffeeState = error == .forbidden ? .restricted(error.userMessage) : .failed(error.userMessage)
        } catch is CancellationError {
            return
        } catch {
            guard currentEpoch == epoch else { return }
            coffeeState = .failed(MemberDataError.unavailable.userMessage)
        }
    }

    func loadProfile() async {
        guard let token = validToken() else { return }
        let currentEpoch = epoch
        profileState = .loading

        do {
            let response = try await dataService.fetchProfile(token: token)
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            profileState = .ready(bundle: response.data)
        } catch let error as MemberDataError {
            guard currentEpoch == epoch else { return }
            if error == .unauthorized { onUnauthorized(); return }
            profileState = error == .forbidden ? .restricted(error.userMessage) : .failed(error.userMessage)
        } catch is CancellationError {
            return
        } catch {
            guard currentEpoch == epoch else { return }
            profileState = .failed(MemberDataError.unavailable.userMessage)
        }
    }

    func loadNotifications(number: Int = 1) async {
        guard let token = validToken() else { return }
        historyPages[.notifications] = nil
        let currentEpoch = epoch
        notificationsState = .loading

        do {
            let response = try await dataService.fetchNotifications(token: token, page: number)
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            historyPages[.notifications] = try HistoryPage(
                requested: number, current: response.meta?.currentPage ?? 1, last: response.meta?.lastPage ?? 1
            )
            notificationsState = response.data.isEmpty ? .empty : .ready(items: response.data)
        } catch let error as MemberDataError {
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            if error == .unauthorized { onUnauthorized(); return }
            notificationsState = error == .forbidden ? .restricted(error.userMessage) : .failed(error.userMessage)
        } catch is CancellationError {
            return
        } catch {
            guard currentEpoch == epoch, !Task.isCancelled else { return }
            notificationsState = .failed(MemberDataError.unavailable.userMessage)
        }
    }

    private func validToken() -> String? {
        guard let token = tokenProvider(),
              !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            onUnauthorized()
            return nil
        }
        return token
    }

    private func handleError(
        _ error: MemberDataError,
        epoch expectedEpoch: Int,
        assign: (MemberHomeState) -> Void
    ) {
        guard expectedEpoch == epoch else { return }
        switch error {
        case .unauthorized:
            onUnauthorized()
        case .forbidden:
            assign(.restricted(error.userMessage))
        default:
            assign(.failed(error.userMessage))
        }
    }
}
