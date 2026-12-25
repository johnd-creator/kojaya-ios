import SwiftUI

/// Read-only unified transactions view (P06B).
struct MemberTransactionsView: View {
    let state: MemberTransactionsState
    let onRetry: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            switch state {
            case .loading:
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Memuat transaksi...")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .empty:
                ContentUnavailableView {
                    Label("Belum ada transaksi", systemImage: "tray")
                } description: {
                    Text("Riwayat transaksi anggota akan tampil di sini.")
                } actions: {
                    Button("Muat ulang", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .restricted(let reason):
                ContentUnavailableView {
                    Label("Akses transaksi dibatasi", systemImage: "lock.shield")
                } description: {
                    Text(reason)
                }

            case .failed(let message):
                ContentUnavailableView {
                    Label("Gagal memuat transaksi", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Coba lagi", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .ready(let summary, let transactions):
                List {
                    Section {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Ringkasan Transaksi")
                                    .font(.headline)
                                if let summary {
                                    Text("\(summary.totalCount) transaksi · Total \(RupiahFormatter.format(summary.totalAmount))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                } else {
                                    Text("Tampilan riwayat baca saja.")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer(minLength: 0)
                            if !dynamicTypeSize.isAccessibilitySize {
                                KojayaArtworkView(asset: .homeTransactions, size: 52)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    Section("Riwayat") {
                        if transactions.isEmpty {
                            Text("Belum ada transaksi pada periode ini.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(transactions) { item in
                                HStack(alignment: .top, spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.title)
                                            .font(.subheadline.weight(.medium))
                                        if let subtitle = item.subtitle {
                                            Text(subtitle)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        if let date = item.date {
                                            Text(date)
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 4) {
                                        Text(RupiahFormatter.format(item.amount))
                                            .font(.subheadline.bold())
                                        Text(item.status)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .accessibilityElement(children: .combine)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Transaksi")
    }
}

#Preview {
    NavigationStack {
        MemberTransactionsView(
            state: .ready(
                summary: UnifiedTransactionsSummary(
                    totalCount: 1,
                    posCount: 1,
                    paymentCount: 0,
                    totalAmount: Decimal(string: "35000")!
                ),
                transactions: [
                    UnifiedTransaction(
                        id: "tx-1",
                        source: "pos",
                        title: "Pembelian Toko (simulasi)",
                        subtitle: "Struk #DEMO-01",
                        amount: Decimal(string: "35000")!,
                        date: "2026-12-12",
                        status: "COMPLETED",
                        isPOS: true
                    )
                ]
            ),
            onRetry: {}
        )
    }
}
