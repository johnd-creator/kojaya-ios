import SwiftUI

/// Read-only member loans list view (P06A).
///
/// Loan applications and restructure requests are separated into dedicated PRs
/// with server verification and idempotency handling.
struct MemberLoansView: View {
    let state: MemberLoansState
    let onRetry: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            switch state {
            case .loading:
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Memuat data pinjaman...")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .empty:
                ContentUnavailableView {
                    Label("Belum ada pinjaman", systemImage: "tray")
                } description: {
                    Text("Saat ini belum ada data pinjaman aktif atau riwayat pinjaman.")
                } actions: {
                    Button("Muat ulang", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .restricted(let reason):
                ContentUnavailableView {
                    Label("Akses pinjaman dibatasi", systemImage: "lock.shield")
                } description: {
                    Text(reason)
                }

            case .failed(let message):
                ContentUnavailableView {
                    Label("Gagal memuat pinjaman", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Coba lagi", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .ready(let loans):
                List {
                    Section {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Ringkasan Pinjaman")
                                    .font(.headline)
                                Text("Tampilan baca saja untuk memantau sisa kewajiban dan status pinjaman.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            if !dynamicTypeSize.isAccessibilitySize {
                                KojayaArtworkView(asset: .homeLoan, size: 52)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    Section("Daftar Pinjaman") {
                        if loans.isEmpty {
                            Text("Belum ada riwayat pinjaman.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(loans) { loan in
                                loanRow(loan)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Pinjaman")
    }

    private func loanRow(_ loan: MemberLoan) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(loan.loanType?.name ?? "Pinjaman Anggota")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(loan.statusLabel)
                    .font(.caption.bold())
                    .foregroundStyle(statusColor(for: loan.status))
            }
            if let referenceNo = loan.referenceNo {
                Text("No. Referensi: \(referenceNo)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            HStack {
                Text("Pokok: \(RupiahFormatter.format(loan.principalAmount))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("Sisa: \(RupiahFormatter.format(loan.outstandingAmount))")
                    .font(.caption.bold())
            }
            if loan.termMonths > 0 {
                Text("Tenor: \(loan.termMonths) bulan · Angsuran: \(RupiahFormatter.format(loan.installmentAmount))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func statusColor(for status: String) -> Color {
        switch status.uppercased() {
        case "PAID", "CLOSED", "APPROVED":
            return KojayaBrandColor.primaryGreen
        case "REJECTED":
            return .red
        default:
            return .orange
        }
    }
}

#Preview {
    NavigationStack {
        MemberLoansView(
            state: .ready(loans: [
                MemberLoan(
                    id: 1,
                    referenceNo: "LN-DEMO-001",
                    principalAmount: Decimal(string: "2000000")!,
                    installmentAmount: Decimal(string: "200000")!,
                    totalAmount: Decimal(string: "2200000")!,
                    outstandingAmount: Decimal(string: "1000000")!,
                    termMonths: 11,
                    firstDueDate: "2027-01-15",
                    status: "ACTIVE",
                    loanType: LoanTypeRef(id: 1, code: "REG", name: "Pinjaman Reguler", description: nil)
                )
            ]),
            onRetry: {}
        )
    }
}
