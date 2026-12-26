import SwiftUI

@main
struct KojayaApp: App {
    @Environment(\.colorScheme) private var colorScheme
    private let runtimeMode: AppRuntimeMode = {
        #if DEBUG
        let environment = ProcessInfo.processInfo.environment
        if environment[AppRuntimeConfig.baseURLKey] != nil ||
            environment[AppRuntimeConfig.allowedHostsKey] != nil {
            return AppRuntimeConfig.resolve(infoDictionary: environment)
        }
        #endif
        return AppRuntimeConfig.resolve(infoDictionary: Bundle.main.infoDictionary)
    }()

    var body: some Scene {
        WindowGroup {
            MemberRootView(runtimeMode: runtimeMode)
                .tint(colorScheme == .dark ? .mint : KojayaBrandColor.primaryGreen)
        }
    }
}
