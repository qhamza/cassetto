import SwiftUI

@main
struct CassettoApp: App {
    @State private var openCount = OpenCounter(defaults: .standard).increment()

    var body: some Scene {
        WindowGroup {
            InstallCheckView(openCount: openCount)
        }
    }
}
