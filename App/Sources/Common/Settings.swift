import SBCoachKit
import SwiftUI

/// `@AppStorage` keys. The rider profile is three small enums, so plain user defaults are enough.
enum SettingsKey {
    static let onboarded = "onboarded"
    static let stance = "stance"
    static let board = "board"
    static let mount = "mount"
}

/// Stance, board type and mount mode pickers, shared by onboarding and settings.
struct ProfileForm: View {
    @AppStorage(SettingsKey.stance) private var stance: Stance = .regular
    @AppStorage(SettingsKey.board) private var board: BoardType = .surfskate
    @AppStorage(SettingsKey.mount) private var mount: MountMode = .pocket

    var body: some View {
        Section {
            Picker("Stance", selection: $stance) {
                Text("Regular (left foot forward)").tag(Stance.regular)
                Text("Goofy (right foot forward)").tag(Stance.goofy)
            }
        } footer: {
            Text("Not sure? Lesson A1 helps you find out.")
        }

        Section {
            Picker("Board", selection: $board) {
                Text("Surfskate").tag(BoardType.surfskate)
                Text("Regular skateboard").tag(BoardType.regular)
            }
        } footer: {
            Text("A surfskate feels more like a snowboard. Both work.")
        }

        Section {
            Picker("Phone position", selection: $mount) {
                Text("In my pocket").tag(MountMode.pocket)
                Text("Under the board").tag(MountMode.board)
            }
        } footer: {
            Text("Under the board, between the trucks, gives the most accurate edge angles. Use a slim, hard case and check the ground clearance first. In a pocket is safest for beginners.")
        }
    }
}

struct SettingsView: View {
    var body: some View {
        Form {
            ProfileForm()
            Section {
                NavigationLink("Sensor check") { SensorCheckView() }
            } footer: {
                Text("See the live edge angle and record raw sensor data.")
            }
        }
        .navigationTitle("Settings")
    }
}

/// Debug-build-only switches, set with launch arguments (e.g. `-unlockAll YES` in a UI test or the Xcode scheme).
enum DebugOptions {
    /// Opens every lesson, to test later drills without passing the earlier ones.
    static var unlockAll: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "unlockAll")
        #else
        false
        #endif
    }
}
