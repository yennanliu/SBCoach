import SwiftData
import SwiftUI

@main
struct SBCoachApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: AttemptRecord.self)
    }
}
