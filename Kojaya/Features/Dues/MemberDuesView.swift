import SwiftUI

/// Read-only member dues invoice list view (P06A).
///
/// Payment intents and proof uploads are separated into dedicated PRs with
/// server verification and idempotency handling.
struct MemberDuesView: View {
    let state: MemberDuesState
    let onRetry: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            switch state {
            case .loading:
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Memuat tagihan iuran...")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .empty:
                ContentUnavailableView {
                    Label("Tidak ada tagihan iuran", systemImage: "checkmark.circle")
                } description: {
                    Text("Belum ada tagihan iuran yang perlu ditampilkan saat ini.")
                } actions: {
                    Button("Muat ulang", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .restricted(let reason):
                ContentUnavailableView {
                    Label("Akses iuran dibatasi", systemImage: "lock.shield")
                } description: {
                    Text(reason)
                }

            case .failed(let message):
                ContentUnavailableView {
                    Label("Gagal memuat iuran", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Coba lagi", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .ready(let invoices):
                List {
                    Section {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Daftar Tagihan Iuran")
                                    .font(.headline)
                                Text("Tampilan baca saja. Pembayaran diproses pada alur terverifikasi terpisah.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            if !dynamicTypeSize.isAccessibilitySize {
                                KojayaArtworkView(asset: .homeDues, size: 52)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    Section("Tagihan") {
                        if invoices.isEmpty {
                            Text("Tidak ada tagihan iuran saat ini.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(invoices) { invoice in
                                invoiceRow(invoice)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Iuran")
    }

    private func invoiceRow(_ invoice: MemberInvoice) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(invoice.contributionType?.name ?? "Iuran Anggota")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(invoice.statusLabel)
                    .font(.caption.bold())
                    .foregroundStyle(invoice.status.uppercased() == "PAID" ? KojayaBrandColor.primaryGreen : .orange)
            }
            if let period = invoice.period {
                Text("Periode: \(period)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack {
                Text("Nominal: \(RupiahFormatter.format(invoice.amount))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if let remaining = invoice.remainingAmount {
                    if remaining > 0 {
                        Text("Sisa: \(RupiahFormatter.format(remaining))")
                            .font(.caption.bold())
                    }
                } else {
                    Text("Sisa: belum tersedia")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            if let dueDate = invoice.dueDate {
                Text("Jatuh tempo: \(dueDate)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        MemberDuesView(
            state: .ready(invoices: [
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
                )
            ]),
            onRetry: {}
        )
    }
}
