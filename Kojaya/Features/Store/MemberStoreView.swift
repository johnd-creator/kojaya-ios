import SwiftUI

/// Read-only member store catalog view (P06C).
struct MemberStoreView: View {
    let state: MemberCatalogState
    let onRetry: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            switch state {
            case .loading:
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Memuat katalog toko...")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .empty:
                ContentUnavailableView {
                    Label("Produk belum tersedia", systemImage: "tray")
                } description: {
                    Text("Belum ada produk toko yang dapat ditampilkan saat ini.")
                } actions: {
                    Button("Muat ulang", action: onRetry)
                        .buttonStyle(.borderedProminent)
                        .tint(KojayaBrandColor.primaryGreen)
                }

            case .restricted(let reason):
                ContentUnavailableView {
                    Label("Akses toko dibatasi", systemImage: "lock.shield")
                } description: {
                    Text(reason)
                }

            case .failed(let message):
                ContentUnavailableView {
                    Label("Gagal memuat toko", systemImage: "exclamationmark.triangle")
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
                                Text("Katalog Toko Koperasi")
                                    .font(.headline)
                                Text("Tampilan baca saja untuk melihat ketersediaan produk.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                            if !dynamicTypeSize.isAccessibilitySize {
                                KojayaArtworkView(asset: .homeStore, size: 52)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    Section("Produk") {
                        if items.isEmpty {
                            Text("Belum ada produk tersedia.")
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
        .navigationTitle("Toko")
    }
}

#Preview {
    NavigationStack {
        MemberStoreView(
            state: .ready(items: [
                MemberCatalogItem(
                    id: "store-preview-1",
                    name: "Beras Koperasi 5kg (simulasi)",
                    category: "Sembako",
                    price: Decimal(string: "68000")!,
                    stock: 12,
                    isAvailable: true
                )
            ]),
            onRetry: {}
        )
    }
}
