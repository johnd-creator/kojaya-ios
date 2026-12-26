import Foundation

/// Synthetic offline fixtures powering the end-to-end member demo without any server calls.
enum SimulatedMemberFixtures {
    static let defaultAbilities = ["profile:read", "member:read"]

    static func makeLoginService(
        scenario: SimulatedLoginScenario = .success,
        delayNanoseconds: UInt64 = 350_000_000,
        tokenStore: (any TokenStore)? = nil
    ) -> SimulatedLoginService {
        SimulatedLoginService(
            scenario: scenario,
            delayNanoseconds: delayNanoseconds,
            abilities: defaultAbilities,
            memberStatus: "ACTIVE",
            lifecycleExperience: MemberLifecycleExperience.active.rawValue,
            tokenStore: tokenStore
        )
    }

    static func homeSummary(for snapshot: SessionSnapshot) -> MemberHomeSummary {
        MemberHomeSummary(
            memberName: snapshot.user.name,
            memberStatusLabel: "Anggota Aktif · Simulasi",
            savingsBalance: Decimal(string: "1250000")!,
            loanOutstanding: Decimal(string: "500000")!,
            pointsBalance: pointsBalance.totalPoints,
            pendingInvoices: 1,
            unreadNotifications: 1
        )
    }

    static let savingsSummary = SavingsSummary(
        totalBalance: Decimal(string: "1250000")!,
        totalPaid: Decimal(string: "1250000")!,
        pendingInvoices: 1,
        pendingInvoiceAmount: Decimal(string: "50000")!
    )

    static let savingsEntries: [SavingsLedgerEntry] = [
        SavingsLedgerEntry(
            id: 1,
            entryType: "CREDIT",
            ledgerScope: "savings",
            category: "wajib",
            contributionType: SavingsContributionType(
                id: 1,
                code: "WAJIB",
                name: "Simpanan Wajib",
                category: "wajib"
            ),
            description: "Setoran bulan berjalan (simulasi)",
            postedAt: "2026-12-01",
            debit: 0,
            credit: Decimal(string: "50000")!,
            balanceDelta: Decimal(string: "50000")!
        ),
        SavingsLedgerEntry(
            id: 2,
            entryType: "CREDIT",
            ledgerScope: "savings",
            category: "pokok",
            contributionType: SavingsContributionType(
                id: 2,
                code: "POKOK",
                name: "Simpanan Pokok",
                category: "pokok"
            ),
            description: "Saldo awal anggota (simulasi)",
            postedAt: "2025-01-10",
            debit: 0,
            credit: Decimal(string: "1200000")!,
            balanceDelta: Decimal(string: "1200000")!
        )
    ]

    static let duesInvoices: [MemberInvoice] = [
        MemberInvoice(
            id: 1,
            period: "2026-12",
            amount: Decimal(string: "50000")!,
            paidAmount: 0,
            remainingAmount: Decimal(string: "50000")!,
            dueDate: "2026-12-31",
            status: "UNPAID",
            contributionType: SavingsContributionType(
                id: 1,
                code: "WAJIB",
                name: "Simpanan Wajib",
                category: "wajib"
            )
        ),
        MemberInvoice(
            id: 2,
            period: "2026-11",
            amount: Decimal(string: "50000")!,
            paidAmount: Decimal(string: "50000")!,
            remainingAmount: 0,
            dueDate: "2026-11-30",
            status: "PAID",
            contributionType: SavingsContributionType(
                id: 1,
                code: "WAJIB",
                name: "Simpanan Wajib",
                category: "wajib"
            )
        )
    ]

    static let loans: [MemberLoan] = [
        MemberLoan(
            id: 1,
            loanTypeID: 1,
            referenceNo: "LN-DEMO-001",
            principalAmount: Decimal(string: "1000000")!,
            installmentAmount: Decimal(string: "100000")!,
            totalAmount: Decimal(string: "1100000")!,
            outstandingAmount: Decimal(string: "500000")!,
            termMonths: 11,
            firstDueDate: "2027-01-15",
            status: "ACTIVE",
            approvalStage: "completed",
            loanType: LoanTypeRef(id: 1, code: "REG", name: "Pinjaman Reguler", description: nil)
        )
    ]

    static let pointsBalance = PointsBalance(
        totalPoints: 320,
        pointsEarned: 400,
        pointsRedeemed: 80,
        memberTier: "Silver",
        nextTier: "Gold",
        pointsToNextTier: 180
    )

    static let pointHistory: [PointTransaction] = [
        PointTransaction(
            id: "pt-demo-1",
            transactionDate: "2026-12-10",
            transactionType: "EARNED",
            points: 50,
            balanceBefore: 270,
            balanceAfter: 320,
            description: "Pembayaran iuran tepat waktu (simulasi)"
        )
    ]

    static let transactionsSummary = UnifiedTransactionsSummary(
        totalCount: 2,
        posCount: 1,
        paymentCount: 1,
        totalAmount: Decimal(string: "85000")!
    )

    static let transactions: [UnifiedTransaction] = [
        UnifiedTransaction(
            id: "tx-demo-1",
            source: "pos",
            title: "Belanja Toko Koperasi (simulasi)",
            subtitle: "Struk #DEMO-01",
            amount: Decimal(string: "35000")!,
            date: "2026-12-12",
            status: "COMPLETED",
            isPOS: true
        ),
        UnifiedTransaction(
            id: "tx-demo-2",
            source: "payment",
            title: "Simpanan Wajib Nov 2026 (simulasi)",
            subtitle: "Pembayaran terverifikasi",
            amount: Decimal(string: "50000")!,
            date: "2026-11-28",
            status: "APPROVED",
            isPOS: false
        )
    ]

    static let storeItems: [MemberCatalogItem] = [
        MemberCatalogItem(
            id: "store-item-1",
            name: "Beras Koperasi 5kg (simulasi)",
            category: "Sembako",
            price: Decimal(string: "68000")!,
            stock: 12,
            isAvailable: true
        ),
        MemberCatalogItem(
            id: "store-item-2",
            name: "Minyak Goreng 1L (simulasi)",
            category: "Sembako",
            price: Decimal(string: "18000")!,
            stock: 0,
            isAvailable: false
        )
    ]

    static let storeCreditAccount = MemberStoreAccount(
        id: 1,
        balance: Decimal(string: "150000")!,
        creditLimit: Decimal(string: "500000")!,
        availableCredit: Decimal(string: "650000")!,
        availableSpending: Decimal(string: "650000")!,
        balanceLabel: "Saldo tersimpan",
        status: "active",
        statusLabel: "Aktif"
    )

    static let coffeeItems: [MemberCatalogItem] = [
        MemberCatalogItem(
            id: "coffee-item-10",
            name: "Es Kopi Susu Kojaya (simulasi)",
            category: "Signature",
            price: Decimal(string: "18000")!,
            isAvailable: true
        ),
        MemberCatalogItem(
            id: "coffee-item-11",
            name: "Americano Dingin (simulasi)",
            category: "Espresso",
            price: Decimal(string: "15000")!,
            isAvailable: true
        )
    ]

    static let payments: [MemberPaymentRecord] = [
        MemberPaymentRecord(
            id: 1,
            invoiceID: 2,
            amount: Decimal(string: "50000")!,
            paymentMethod: "QRIS",
            paidAt: "2026-11-28",
            status: "APPROVED",
            referenceNo: "PAY-DEMO-01",
            receiptNo: "RCP-DEMO-01",
            hasReceipt: true
        )
    ]

    static func profileBundle(for user: SessionUser) -> MemberProfileBundle {
        MemberProfileBundle(
            user: user,
            member: MemberProfileDetails(
                id: 1,
                memberNo: "KJ-DEMO-001",
                name: user.name,
                email: user.email,
                phone: nil,
                address: nil,
                status: "ACTIVE",
                validationStatus: "ACTIVE",
                joinedAt: "2025-01-10",
                membershipTypeLabel: "Anggota Biasa (Simulasi)",
                bankName: "Bank Contoh",
                bankAccountNumber: "1234567890",
                organization: MemberOrganization(id: "org-demo", name: "Koperasi Jaya Bersama")
            )
        )
    }

    static let notifications: [MemberNotificationItem] = [
        MemberNotificationItem(
            id: "notif-demo-1",
            title: "Pengingat Iuran (simulasi)",
            message: "Tagihan simpanan wajib bulan berjalan sudah tersedia.",
            createdAt: "2026-12-01",
            readAt: nil
        ),
        MemberNotificationItem(
            id: "notif-demo-2",
            title: "Selamat datang di Kojaya iOS (simulasi)",
            message: "Seluruh angka pada demo ini menggunakan data fiktif.",
            createdAt: "2026-11-25",
            readAt: "2026-11-25"
        )
    ]
}

/// Offline `SessionService` used by the default simulation app shell.
struct SimulatedSessionService: SessionService {
    func fetchSession(token: String) async throws -> SessionResponse {
        SessionResponse(
            user: SessionUser(id: 1, name: "Anggota Demo", email: "demo@example.org"),
            token: SessionTokenMetadata(
                name: "Simulasi iOS",
                abilities: SimulatedMemberFixtures.defaultAbilities,
                tokenApp: "member",
                tokenVersion: 1
            )
        )
    }

    func logout(token: String) async throws {}
}

/// Offline `MemberDataService` feeding synthetic fixtures through the exact same
/// loader pipeline as live QA mode.
struct SimulatedMemberDataService: MemberDataService {
    func fetchDashboard(token: String) async throws -> MemberDashboardResponse {
        let user = SessionUser(id: 1, name: "Anggota Demo", email: "demo@example.org")
        let profile = SimulatedMemberFixtures.profileBundle(for: user).member
        return MemberDashboardResponse(
            data: MemberDashboardPayload(
                member: profile,
                summary: MemberDashboardSummary(
                    savingsBalance: SimulatedMemberFixtures.savingsSummary.totalBalance,
                    pendingInvoices: SimulatedMemberFixtures.savingsSummary.pendingInvoices,
                    activeLoans: SimulatedMemberFixtures.loans.count,
                    loanOutstanding: Decimal(string: "500000")!,
                    pointsBalance: SimulatedMemberFixtures.pointsBalance.totalPoints,
                    memberTier: SimulatedMemberFixtures.pointsBalance.memberTier,
                    unreadNotifications: 1
                )
            )
        )
    }

    func fetchSavingsSummary(token: String) async throws -> SavingsSummaryResponse {
        SavingsSummaryResponse(data: SimulatedMemberFixtures.savingsSummary)
    }

    func fetchSavingsLedger(token: String, page: Int) async throws -> SavingsLedgerPage {
        SavingsLedgerPage(
            data: SimulatedMemberFixtures.savingsEntries,
            currentPage: 1,
            lastPage: 1,
            perPage: 20,
            total: SimulatedMemberFixtures.savingsEntries.count
        )
    }

    func fetchDuesInvoices(token: String, page: Int) async throws -> MemberInvoicePage {
        MemberInvoicePage(
            data: SimulatedMemberFixtures.duesInvoices,
            currentPage: 1,
            lastPage: 1,
            perPage: 15,
            total: SimulatedMemberFixtures.duesInvoices.count
        )
    }

    func fetchPayments(token: String, page: Int) async throws -> MemberPaymentPage {
        MemberPaymentPage(
            data: SimulatedMemberFixtures.payments,
            currentPage: 1,
            lastPage: 1,
            perPage: 15,
            total: SimulatedMemberFixtures.payments.count
        )
    }

    func fetchLoans(token: String, page: Int) async throws -> MemberLoanPage {
        MemberLoanPage(
            data: SimulatedMemberFixtures.loans,
            currentPage: 1,
            lastPage: 1,
            perPage: 15,
            total: SimulatedMemberFixtures.loans.count
        )
    }

    func fetchPointsBalance(token: String) async throws -> PointsBalanceResponse {
        PointsBalanceResponse(success: true, data: SimulatedMemberFixtures.pointsBalance)
    }

    func fetchPointsHistory(token: String, page: Int) async throws -> PointHistoryPage {
        PointHistoryPage(
            data: SimulatedMemberFixtures.pointHistory,
            currentPage: 1,
            lastPage: 1,
            perPage: 15,
            total: SimulatedMemberFixtures.pointHistory.count
        )
    }

    func fetchUnifiedTransactions(token: String, page: Int) async throws -> UnifiedTransactionsResponse {
        let items = SimulatedMemberFixtures.transactions
        guard (1...items.count).contains(page) else { throw MemberDataError.invalidResponse }
        return UnifiedTransactionsResponse(
            data: [items[page - 1]],
            summary: SimulatedMemberFixtures.transactionsSummary,
            meta: LaravelPaginationMeta(currentPage: page, lastPage: items.count, perPage: 1, total: items.count)
        )
    }

    func fetchStoreCatalog(token: String) async throws -> MemberCatalogResponse {
        MemberCatalogResponse(
            data: MemberCatalogPayload(
                categories: ["Semua", "Sembako"],
                items: SimulatedMemberFixtures.storeItems
            )
        )
    }

    func fetchStoreAccountSummary(token: String) async throws -> MemberStoreAccountResponse {
        MemberStoreAccountResponse(data: SimulatedMemberFixtures.storeCreditAccount)
    }

    func fetchCoffeeMenu(token: String) async throws -> MemberCatalogResponse {
        MemberCatalogResponse(
            data: MemberCatalogPayload(
                categories: ["Semua", "Signature", "Espresso"],
                items: SimulatedMemberFixtures.coffeeItems
            )
        )
    }

    func fetchProfile(token: String) async throws -> MemberProfileResponse {
        let user = SessionUser(id: 1, name: "Anggota Demo", email: "demo@example.org")
        return MemberProfileResponse(data: SimulatedMemberFixtures.profileBundle(for: user))
    }

    func fetchNotifications(token: String, page: Int) async throws -> MemberNotificationsResponse {
        MemberNotificationsResponse(data: SimulatedMemberFixtures.notifications)
    }
}
