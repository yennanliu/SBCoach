import SwiftUI

@main
struct SBCoachApp: App {
    init() {
        DebugOptions.resetIfRequested()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(AttemptStore.shared)
        }
    }
}
