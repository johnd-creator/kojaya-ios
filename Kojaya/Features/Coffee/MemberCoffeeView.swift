import SwiftUI

/// Read-only member coffee menu view (P06C).
struct MemberCoffeeView: View {
    let state: MemberCatalogState
    let onRetry: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            switch state {
            case .loading:
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Memuat menu kopi...")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .empty:
                ContentUnavailableView {
                    Label("Menu kopi belum tersedia", systemImage: "tray")
                } description: {
                    Text("Belum ada menu kopi yang tersedia saat ini.")
                } actions: {
                    Button("Muat ulang", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .restricted(let reason):
                ContentUnavailableView {
                    Label("Akses menu kopi dibatasi", systemImage: "lock.shield")
                } description: {
                    Text(reason)
                }

            case .failed(let message):
                ContentUnavailableView {
                    Label("Gagal memuat menu kopi", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Coba lagi", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .ready(let items):
                List {
                    Section {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Menu Kopi Kantin Kojaya")
                                    .font(.headline)
                                Text("Tampilan baca saja. Pemesanan diproses di alur terverifikasi terpisah.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            if !dynamicTypeSize.isAccessibilitySize {
                                KojayaArtworkView(asset: .homeCoffee, size: 52)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    Section("Pilihan Menu") {
                        if items.isEmpty {
                            Text("Belum ada menu tersedia.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(items) { item in
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.name)
                                            .font(.subheadline.weight(.medium))
                                        if let category = item.category {
                                            Text(category)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Text(item.isAvailable ? "Tersedia" : "Habis")
                                            .font(.caption2.bold())
                                            .foregroundStyle(item.isAvailable ? KojayaBrandColor.primaryGreen : .red)
                                    }
                                    Spacer()
                                    Text(RupiahFormatter.format(item.price))
                                        .font(.subheadline.bold())
                                }
                                .accessibilityElement(children: .combine)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Kopi")
    }
}

#Preview {
    NavigationStack {
        MemberCoffeeView(
            state: .ready(items: [
                MemberCatalogItem(
                    id: "coffee-preview-10",
                    name: "Es Kopi Susu Kojaya (simulasi)",
                    category: "Signature",
                    price: Decimal(string: "18000")!,
                    isAvailable: true
                )
            ]),
            onRetry: {}
        )
    }
}
