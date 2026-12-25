import SwiftUI

@main
struct KojayaApp: App {
    var body: some Scene {
        WindowGroup {
            MemberLoginView(service: SimulatedLoginService())
        }
    }
}
