import SwiftUI

/// Read-only member payment history view (`GET /api/v1/member/payments`).
struct MemberPaymentsView: View {
    let state: MemberPaymentsState
    let onRetry: () -> Void

    var body: some View {
        Group {
            switch state {
            case .loading:
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Memuat riwayat pembayaran...")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .empty:
                ContentUnavailableView {
                    Label("Belum ada riwayat pembayaran", systemImage: "tray")
                } description: {
                    Text("Pembayaran iuran yang sudah tercatat akan tampil di sini.")
                } actions: {
                    Button("Muat ulang", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .restricted(let reason):
                ContentUnavailableView {
                    Label("Akses riwayat pembayaran dibatasi", systemImage: "lock.shield")
                } description: {
                    Text(reason)
                }

            case .failed(let message):
                ContentUnavailableView {
                    Label("Gagal memuat riwayat pembayaran", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Coba lagi", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .ready(let payments):
                List {
                    if payments.isEmpty {
                        Text("Belum ada riwayat pembayaran yang tercatat.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(payments) { payment in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(payment.referenceNo ?? "Pembayaran #\(payment.id)")
                                        .font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text(payment.statusLabel)
                                        .font(.caption.bold())
                                        .foregroundStyle(statusColor(payment.status))
                                }
                                Text(RupiahFormatter.format(payment.amount))
                                    .font(.subheadline.bold())
                                HStack {
                                    if let method = payment.paymentMethod {
                                        Text(method)
                                    }
                                    if let paidAt = payment.paidAt {
                                        Text("· \(paidAt)")
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
        }
        .navigationTitle("Riwayat Pembayaran")
    }

    private func statusColor(_ status: String) -> Color {
        switch status.uppercased() {
        case "APPROVED", "PAID":
            return KojayaBrandColor.primaryGreen
        case "REJECTED", "FAILED":
            return .red
        default:
            return .orange
        }
    }
}

#Preview {
    NavigationStack {
        MemberPaymentsView(
            state: .ready(payments: [
                MemberPaymentRecord(
                    id: 1,
                    amount: Decimal(string: "50000")!,
                    paymentMethod: "QRIS",
                    paidAt: "2026-11-28",
                    status: "APPROVED",
                    referenceNo: "PAY-DEMO-01"
                )
            ]),
            onRetry: {}
        )
    }
}
