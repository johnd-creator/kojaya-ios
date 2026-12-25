import SwiftUI

/// Read-only member store credit summary view (P06C).
///
/// Uses `home_store_credit`, distinct from `home_wallet` on the home balance card.
struct MemberStoreCreditView: View {
    let state: MemberStoreCreditState
    let onRetry: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            switch state {
            case .loading:
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Memuat Saldo Toko...")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .empty:
                ContentUnavailableView {
                    Label("Saldo Toko belum tersedia", systemImage: "tray")
                } description: {
                    Text("Akun Saldo Toko Anda belum aktif atau belum memiliki data.")
                } actions: {
                    Button("Muat ulang", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .restricted(let reason):
                ContentUnavailableView {
                    Label("Akses Saldo Toko dibatasi", systemImage: "lock.shield")
                } description: {
                    Text(reason)
                }

            case .failed(let message):
                ContentUnavailableView {
                    Label("Gagal memuat Saldo Toko", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Coba lagi", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .ready(let account):
                List {
                    Section {
                        HStack(alignment: .center, spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(account.balanceLabel)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text(RupiahFormatter.format(account.balance))
                                    .font(.title2.bold())
                                    .foregroundStyle(account.isNegative ? .red : .primary)
                                Text("Status: \(account.statusLabel)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            if !dynamicTypeSize.isAccessibilitySize {
                                KojayaArtworkView(asset: .homeStoreCredit, size: 60)
                            }
                        }
                        .padding(.vertical, 4)

                        LabeledContent("Limit kredit", value: RupiahFormatter.format(account.creditLimit))
                        LabeledContent("Tersedia untuk belanja", value: RupiahFormatter.format(account.availableSpending))
                    }
                }
            }
        }
        .navigationTitle("Saldo Toko")
    }
}

#Preview {
    NavigationStack {
        MemberStoreCreditView(
            state: .ready(
                account: MemberStoreAccount(
                    id: 1,
                    balance: Decimal(string: "150000")!,
                    creditLimit: Decimal(string: "500000")!,
                    availableCredit: Decimal(string: "650000")!,
                    balanceLabel: "Saldo tersimpan",
                    status: "active",
                    statusLabel: "Aktif"
                )
            ),
            onRetry: {}
        )
    }
}
