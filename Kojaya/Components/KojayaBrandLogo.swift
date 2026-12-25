import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Shared Kojaya brand logo view.
///
/// Renders the official `logo_kojaya_full` artwork when supplied by a local
/// branded build, preserving original colors and aspect ratio with a single
/// VoiceOver label. Falls back to plain text in unbranded CI/demo builds
/// without substituting system symbols or emoji.
struct KojayaBrandLogo: View {
    var maxWidth: CGFloat? = 250

    var body: some View {
        logoContent
            .frame(maxWidth: maxWidth, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Kojaya")
            .accessibilityAddTraits(.isImage)
    }

    @ViewBuilder
    private var logoContent: some View {
        #if canImport(UIKit)
        if let image = UIImage(named: "logo_kojaya_full") {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
        } else {
            fallbackWordmark
        }
        #else
        fallbackWordmark
        #endif
    }

    private var fallbackWordmark: some View {
        Text("Kojaya")
            .font(.largeTitle.bold())
            .foregroundStyle(KojayaBrandColor.primaryGreen)
            .dynamicTypeSize(...DynamicTypeSize.accessibility5)
            .accessibilityHidden(true)
    }
}

enum KojayaBrandColor {
    /// Primary brand green matching Android `#2E7D32`.
    static let primaryGreen = Color(red: 46 / 255, green: 125 / 255, blue: 50 / 255)
}

#Preview {
    KojayaBrandLogo()
        .padding()
}
