import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Renders decorative Kojaya home artwork from verified local assets.
///
/// Always hidden from VoiceOver; button labels carry the accessible meaning.
/// Unbranded demos collapse the slot instead of reserving a blank image.
struct KojayaArtworkView: View {
    let asset: KojayaArtworkAsset
    let size: CGFloat

    var body: some View {
        if let image = UIImage(named: asset.rawValue) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        }
    }
}
