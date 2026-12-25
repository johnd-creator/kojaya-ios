import SwiftUI

/// Read-only member notifications list view (P06D).
struct MemberNotificationsView: View {
    let state: MemberNotificationsState
    let onRetry: () -> Void

    var body: some View {
        Group {
            switch state {
            case .loading:
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Memuat notifikasi...")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .empty:
                ContentUnavailableView {
                    Label("Belum ada notifikasi", systemImage: "bell.slash")
                } description: {
                    Text("Pemberitahuan penting koperasi akan tampil di sini.")
                } actions: {
                    Button("Muat ulang", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .restricted(let reason):
                ContentUnavailableView {
                    Label("Akses notifikasi dibatasi", systemImage: "lock.shield")
                } description: {
                    Text(reason)
                }

            case .failed(let message):
                ContentUnavailableView {
                    Label("Gagal memuat notifikasi", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Coba lagi", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .ready(let items):
                List {
                    if items.isEmpty {
                        Text("Tidak ada notifikasi saat ini.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(items) { item in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(item.title)
                                        .font(.subheadline.weight(item.isUnread ? .bold : .medium))
                                    Spacer()
                                    if item.isUnread {
                                        Circle()
                                            .fill(KojayaBrandColor.primaryGreen)
                                            .frame(width: 8, height: 8)
                                            .accessibilityLabel("Belum dibaca")
                                    }
                                }
                                if let message = item.message {
                                    Text(message)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                if let createdAt = item.createdAt {
                                    Text(createdAt)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
        }
        .navigationTitle("Notifikasi")
    }
}

#Preview {
    NavigationStack {
        MemberNotificationsView(
            state: .ready(items: [
                MemberNotificationItem(
                    id: "n-1",
                    title: "Pengingat Iuran (simulasi)",
                    message: "Tagihan bulan berjalan sudah tersedia.",
                    createdAt: "2026-12-01",
                    readAt: nil
                )
            ]),
            onRetry: {}
        )
    }
}
