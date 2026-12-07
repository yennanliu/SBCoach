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

    /// `-unlockAll YES`: open every lesson, to test later drills without passing the earlier ones.
    static var unlockAll: Bool { flag("unlockAll") }

    /// `-resetData YES`: start like a fresh install (no settings, no progress). Used by UI tests.
    static func resetIfRequested() {
        guard flag("resetData") else { return }
        if let bundleId = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: bundleId)
        }
        let support = URL.applicationSupportDirectory
        for name in ["default.store", "default.store-shm", "default.store-wal"] {
            try? FileManager.default.removeItem(at: support.appending(path: name))
        }
    }
}
