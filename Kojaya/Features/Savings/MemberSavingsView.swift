import SwiftUI

/// Read-only member savings view (P06A).
///
/// Write actions such as withdrawal requests are intentionally separated into a
/// dedicated server-verified flow with idempotency and confirmation.
struct MemberSavingsView: View {
    let state: MemberSavingsState
    let onRetry: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            switch state {
            case .loading:
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Memuat simpanan...")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .empty:
                ContentUnavailableView {
                    Label("Data simpanan belum tersedia", systemImage: "tray")
                } description: {
                    Text("Belum ada ringkasan simpanan yang dapat ditampilkan.")
                } actions: {
                    Button("Coba lagi", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .restricted(let reason):
                ContentUnavailableView {
                    Label("Akses simpanan dibatasi", systemImage: "lock.shield")
                } description: {
                    Text(reason)
                }

            case .failed(let message):
                ContentUnavailableView {
                    Label("Gagal memuat simpanan", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Coba lagi", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .ready(let summary, let entries):
                List {
                    Section {
                        HStack(alignment: .center, spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Total Saldo Simpanan")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text(RupiahFormatter.format(summary.totalBalance))
                                    .font(.title2.bold())
                                Text("Total dibayar: \(RupiahFormatter.format(summary.totalPaid))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            if !dynamicTypeSize.isAccessibilitySize {
                                KojayaArtworkView(asset: .homeSavings, size: 64)
                            }
                        }
                        .padding(.vertical, 4)

                        if summary.pendingInvoices > 0 {
                            LabeledContent(
                                "Tagihan tertunda (\(summary.pendingInvoices))",
                                value: RupiahFormatter.format(summary.pendingInvoiceAmount)
                            )
                            .font(.subheadline)
                        }
                    }

                    Section("Mutasi Simpanan") {
                        if entries.isEmpty {
                            Text("Belum ada histori mutasi simpanan.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(entries) { entry in
                                ledgerRow(entry)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Simpanan")
    }

    private func ledgerRow(_ entry: SavingsLedgerEntry) -> some View {
        let isPositive = entry.balanceDelta >= 0
        let formattedDelta = RupiahFormatter.format(entry.balanceDelta)

        return HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.contributionType?.name ?? entry.description ?? "Mutasi simpanan")
                    .font(.subheadline.weight(.medium))
                if let postedAt = entry.postedAt {
                    Text(postedAt)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let description = entry.description, entry.contributionType != nil {
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(formattedDelta)
                .font(.subheadline.bold())
                .foregroundStyle(isPositive ? KojayaBrandColor.primaryGreen : .red)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        MemberSavingsView(
            state: .ready(
                summary: SavingsSummary(
                    totalBalance: Decimal(string: "1250000")!,
                    totalPaid: Decimal(string: "1250000")!,
                    pendingInvoices: 1,
                    pendingInvoiceAmount: Decimal(string: "50000")!
                ),
                entries: [
                    SavingsLedgerEntry(
                        id: 1,
                        entryType: "CREDIT",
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
                    )
                ]
            ),
            onRetry: {}
        )
    }
}
