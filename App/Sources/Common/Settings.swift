import SBCoachKit
import SwiftUI

/// `@AppStorage` keys. The rider profile is three small enums, so plain user defaults are enough.
enum SettingsKey {
    static let onboarded = "onboarded"
    /// App language: "" follows the device, otherwise a `Language` raw value.
    static let language = Language.overrideKey
    static let stance = "stance"
    static let board = "board"
    static let mount = "mount"
    static let reminders = "reminders"
    /// Reminder time, in minutes after midnight.
    static let reminderMinutes = "reminderMinutes"
}

/// Stance, board type and mount mode pickers, shared by onboarding and settings.
struct ProfileForm: View {
    @AppStorage(SettingsKey.stance) private var stance: Stance = .regular
    @AppStorage(SettingsKey.board) private var board: BoardType = .surfskate
    @AppStorage(SettingsKey.mount) private var mount: MountMode = .pocket

    var body: some View {
        LanguagePicker()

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
                Text("Longboard").tag(BoardType.longboard)
            }
        } footer: {
            Text("A surfskate, or a longboard with carving trucks, feels most like a snowboard. A regular skateboard works too: loosen the trucks a little so it leans more easily.")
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


/// Device language, English or Traditional Chinese. Each language is named in itself, so it can be found whatever the current one is.
struct LanguagePicker: View {
    @AppStorage(SettingsKey.language) private var language = ""

    var body: some View {
        Section {
            Picker("Language", selection: $language) {
                Text("Device language").tag("")
                Text(verbatim: "English").tag(Language.en.rawValue)
                Text(verbatim: "繁體中文").tag(Language.zhTW.rawValue)
            }
        }
    }
}
