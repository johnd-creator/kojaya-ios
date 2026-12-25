import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Renders decorative Kojaya home artwork from verified local assets.
///
/// Always hidden from VoiceOver; button labels carry the accessible meaning.
/// Unbranded CI builds leave space without substituting emoji or system icons.
struct KojayaArtworkView: View {
    let asset: KojayaArtworkAsset
    let size: CGFloat

    var body: some View {
        Group {
            #if canImport(UIKit)
            if let image = UIImage(named: asset.rawValue) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                Color.clear
            }
            #else
            Color.clear
            #endif
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
