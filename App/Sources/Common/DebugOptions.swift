import Foundation

/// Debug-build-only switches, set with launch arguments (e.g. `-resetData YES` in a UI test or the Xcode scheme).
/// Release builds ignore them.
enum DebugOptions {
    private static func flag(_ key: String) -> Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: key)
        #else
        false
        #endif
    }

    /// `-legacyNavigation YES`: use the iOS 15 navigation (`NavigationView`, closure links) on any iOS,
    /// so UI tests on a current Simulator exercise it (Xcode 27 has no iOS 15 Simulator).
    static let legacyNavigation = flag("legacyNavigation")

    /// `-resetData YES`: start like a fresh install (no settings, no progress). Used by UI tests.
    static func resetIfRequested() {
        guard flag("resetData") else { return }
        if let bundleId = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: bundleId)
        }
        // Before AttemptStore (1.x builds kept attempts in SwiftData's default.store).
        let support = AppDirectory.applicationSupport
        for name in [AttemptStore.fileName, "default.store", "default.store-shm", "default.store-wal"] {
            try? FileManager.default.removeItem(at: support.appendingPathComponent(name))
        }
    }
}
