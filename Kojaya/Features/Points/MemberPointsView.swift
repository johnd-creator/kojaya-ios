import SwiftUI

/// Read-only member points balance and history view (P06B).
struct MemberPointsView: View {
    let state: MemberPointsState
    let onRetry: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            switch state {
            case .loading:
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Memuat poin...")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .empty:
                ContentUnavailableView {
                    Label("Data poin belum tersedia", systemImage: "tray")
                } description: {
                    Text("Belum ada saldo atau riwayat poin yang dapat ditampilkan.")
                } actions: {
                    Button("Muat ulang", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .restricted(let reason):
                ContentUnavailableView {
                    Label("Akses poin dibatasi", systemImage: "lock.shield")
                } description: {
                    Text(reason)
                }

            case .failed(let message):
                ContentUnavailableView {
                    Label("Gagal memuat poin", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Coba lagi", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .ready(let balance, let history):
                List {
                    Section {
                        HStack(alignment: .center, spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Total Poin")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text("\(balance.totalPoints) poin")
                                    .font(.title2.bold())
                                if let tier = balance.memberTier {
                                    Text("Tingkat: \(tier)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer(minLength: 0)
                            if !dynamicTypeSize.isAccessibilitySize {
                                KojayaArtworkView(asset: .homePoints, size: 68)
                            }
                        }
                        .padding(.vertical, 4)

                        if let nextTier = balance.nextTier, balance.pointsToNextTier > 0 {
                            Text("\(balance.pointsToNextTier) poin lagi menuju tingkat \(nextTier)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Section("Riwayat Poin") {
                        if history.isEmpty {
                            Text("Belum ada riwayat transaksi poin.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(history) { item in
                                HStack(alignment: .top, spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.description ?? item.transactionType)
                                            .font(.subheadline.weight(.medium))
                                        if let date = item.transactionDate {
                                            Text(date)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        if let ref = item.referenceNumber {
                                            Text("Ref: \(ref)")
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    Text(item.isCredit ? "+\(abs(item.points))" : "-\(abs(item.points))")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(item.isCredit ? KojayaBrandColor.primaryGreen : .red)
                                }
                                .accessibilityElement(children: .combine)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Poin")
    }
}

#Preview {
    NavigationStack {
        MemberPointsView(
            state: .ready(
                balance: PointsBalance(
                    totalPoints: 320,
                    pointsEarned: 400,
                    pointsRedeemed: 80,
                    memberTier: "Silver",
                    nextTier: "Gold",
                    pointsToNextTier: 180
                ),
                history: [
                    PointTransaction(
                        id: "pt-1",
                        transactionDate: "2026-12-10",
                        transactionType: "EARNED",
                        points: 50,
                        balanceBefore: 270,
                        balanceAfter: 320,
                        description: "Pembayaran iuran tepat waktu (simulasi)"
                    )
                ]
            ),
            onRetry: {}
        )
    }
}
