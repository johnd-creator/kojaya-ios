import SwiftUI

@main
struct KojayaApp: App {
    private let runtimeMode = AppRuntimeConfig.resolve(infoDictionary: Bundle.main.infoDictionary)

    var body: some Scene {
        WindowGroup {
            MemberRootView(runtimeMode: runtimeMode)
        }
    }
}
