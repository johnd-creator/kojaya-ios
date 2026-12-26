import SwiftUI

struct HistoryScreen<Content: View>: View {
    let page: HistoryPage?
    let load: @MainActor (Int) async -> Void
    let content: (@escaping () -> Void) -> Content
    @State private var number = 1
    @State private var revision = 0

    var body: some View {
        content { revision += 1 }
            .safeAreaInset(edge: .bottom) {
                if let page, page.current == number, page.last > 1 {
                    HStack {
                        Button { number -= 1 } label: {
                            Image(systemName: "chevron.left").frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Halaman sebelumnya")
                        .disabled(number <= 1)
                        Spacer()
                        Text("\(number) / \(page.last)")
                            .monospacedDigit()
                            .accessibilityLabel("Halaman \(number) dari \(page.last)")
                        Spacer()
                        Button { number += 1 } label: {
                            Image(systemName: "chevron.right").frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Halaman berikutnya")
                        .disabled(number >= page.last)
                    }
                    .padding(.horizontal)
                    .background(.regularMaterial)
                }
            }
            .task(id: [number, revision]) { await load(number) }
    }
}
