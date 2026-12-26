import SwiftUI

struct MemberHomeView: View {
    let state: MemberHomeState
    let onRetry: () -> Void
    let onNavigate: (MemberHomeDestination) -> Void

    @State private var balanceVisible = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            switch state {
                case .loading:
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Memuat beranda...")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                case .empty:
                    ContentUnavailableView {
                        Label("Ringkasan belum tersedia", systemImage: "tray")
                    } description: {
                        Text("Belum ada data beranda yang dapat ditampilkan saat ini.")
                    } actions: {
                        Button("Coba lagi", action: onRetry)
                            .buttonStyle(.borderedProminent)
                            .tint(KojayaBrandColor.primaryGreen)
                    }

                case .failed(let message):
                    ContentUnavailableView {
                        Label("Gagal memuat beranda", systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(message)
                    } actions: {
                        Button("Coba lagi", action: onRetry)
                            .buttonStyle(.borderedProminent)
                            .tint(KojayaBrandColor.primaryGreen)
                    }

                case .restricted(let reason):
                    ContentUnavailableView {
                        Label("Akses terbatas", systemImage: "lock.shield")
                    } description: {
                        Text(reason)
                    } actions: {
                        Button("Periksa ulang", action: onRetry)
                            .buttonStyle(.bordered)
                    }

                case .onboarding(let step):
                    ContentUnavailableView {
                        Label("Aktivasi keanggotaan", systemImage: "clock")
                    } description: {
                        Text(MemberHomePolicy.onboardingTitle(for: step))
                    } actions: {
                        Button("Perbarui status", action: onRetry)
                            .buttonStyle(.borderedProminent)
                            .tint(KojayaBrandColor.primaryGreen)
                    }

                case .ready(let summary, let actions):
                    dashboardScroll(summary: summary, actions: actions)
                }
            }
            .background(Color(.systemGroupedBackground))
    }

    private func dashboardScroll(summary: MemberHomeSummary, actions: [HomeQuickAction]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerSection(summary: summary)
                balanceCard(summary: summary)
                duesCard(summary: summary)
                if !actions.isEmpty {
                    quickActionsSection(actions: actions)
                }
            }
            .padding()
        }
    }

    private func headerSection(summary: MemberHomeSummary) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                KojayaBrandLogo(maxWidth: 160)
                Spacer()
                Button {
                    onNavigate(.notifications)
                } label: {
                    Image(systemName: "bell")
                        .frame(width: 44, height: 44)
                        .background(Color(.secondarySystemGroupedBackground), in: Circle())
                }
                .accessibilityLabel("Notifikasi, \(summary.unreadNotifications) belum dibaca")

                Button {
                    onNavigate(.profile)
                } label: {
                    Image(systemName: "person")
                        .frame(width: 44, height: 44)
                        .background(Color(.secondarySystemGroupedBackground), in: Circle())
                }
                .accessibilityLabel("Buka profil")
            }

            Text(summary.memberName)
                .font(.title3.bold())
            Text(summary.memberStatusLabel)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
    }

    private func balanceCard(summary: MemberHomeSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Total Simpanan")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.9))
                        Button {
                            balanceVisible.toggle()
                        } label: {
                            Image(systemName: balanceVisible ? "eye" : "eye.slash")
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel(balanceVisible ? "Sembunyikan saldo" : "Tampilkan saldo")
                    }

                    Text(balanceVisible ? RupiahFormatter.format(summary.savingsBalance) : "Rp •••••••")
                        .font(.title2.bold())
                        .accessibilityLabel(
                            balanceVisible
                                ? "Total simpanan \(RupiahFormatter.format(summary.savingsBalance))"
                                : "Saldo disembunyikan"
                        )
                }

                Spacer(minLength: 0)

                if !dynamicTypeSize.isAccessibilitySize {
                    KojayaArtworkView(asset: .homeWallet, size: 76)
                }
            }

            Divider()

            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout())
            layout {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Pinjaman")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                    Text(balanceVisible ? RupiahFormatter.format(summary.loanOutstanding) : "Rp •••••••")
                        .font(.subheadline.weight(.semibold))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Poin")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                    Text(summary.pointsBalance.map { String($0) } ?? "Lihat di menu")
                        .font(.subheadline.weight(.semibold))
                }
            }
        }
        .padding()
        .foregroundStyle(.white)
        .background(
            LinearGradient(colors: [Color(red: 0.04, green: 0.30, blue: 0.20),
                                    Color(red: 0.08, green: 0.42, blue: 0.24)],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 20)
        )
        .environment(\.colorScheme, .dark)
    }

    private func duesCard(summary: MemberHomeSummary) -> some View {
        let hasBills = summary.pendingInvoices > 0
        let destination: MemberHomeDestination = hasBills ? .dues : .payments

        return Button {
            onNavigate(destination)
        } label: {
            HStack(spacing: 12) {
                if !dynamicTypeSize.isAccessibilitySize {
                    KojayaArtworkView(asset: .homeDues, size: 40)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        hasBills
                            ? "\(summary.pendingInvoices) tagihan belum dibayar"
                            : "Tidak ada tagihan iuran saat ini"
                    )
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                    Text(hasBills ? "Ketuk untuk melihat tagihan" : "Lihat riwayat pembayaran")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(hasBills ? "Buka daftar tagihan" : "Lihat riwayat pembayaran")
    }

    private func quickActionsSection(actions: [HomeQuickAction]) -> some View {
        let columnCount = dynamicTypeSize.isAccessibilitySize ? 1 : (dynamicTypeSize >= .xxLarge ? 2 : 4)
        let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: columnCount)

        return VStack(alignment: .leading, spacing: 8) {
            Text("Aksi Cepat")
                .font(.headline)

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(actions) { action in
                    Button {
                        onNavigate(action.id)
                    } label: {
                        VStack(spacing: 6) {
                            if !dynamicTypeSize.isAccessibilitySize {
                                KojayaArtworkView(asset: action.asset, size: 40)
                            }
                            Text(action.title)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .padding(.vertical, 8)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(action.title)
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        MemberHomeView(
            state: .ready(
                summary: MemberHomeSummary(
                    memberName: "Anggota Demo",
                    memberStatusLabel: "Anggota Aktif · Simulasi",
                    savingsBalance: Decimal(string: "1250000")!,
                    loanOutstanding: Decimal(string: "500000")!,
                    pointsBalance: 320,
                    pendingInvoices: 1,
                    unreadNotifications: 2
                ),
                actions: HomeQuickAction.allActions
            ),
            onRetry: {},
            onNavigate: { _ in }
        )
    }
}
