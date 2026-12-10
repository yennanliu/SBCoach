import SBCoachKit
import SwiftUI

struct RootView: View {
    @AppStorage(SettingsKey.onboarded) private var onboarded = false
    @AppStorage(SettingsKey.language) private var languageChoice = ""
    @AppStorage(SettingsKey.reminders) private var remindersOn = false
    @AppStorage(SettingsKey.reminderMinutes) private var reminderMinutes = 18 * 60
    /// Kept outside the rebuilt content, so changing the language in Settings stays on Settings.
    @State private var tab = Tab.home
    @EnvironmentObject private var store: AttemptStore

    enum Tab { case home, lessons, history, settings }

    var body: some View {
        let language = Language.preferred()
        content
            .alert("Your practice history couldn't be saved", isPresented: Binding(
                get: { store.saveError != nil }, set: { if !$0 { store.saveError = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("The run is kept until the app closes and will be saved with the next one. Check that your iPhone has free space. (\(store.saveError ?? ""))")
            }
            // After the alert, so the alert is in the chosen language too.
            .environment(\.locale, Locale(identifier: language.localeIdentifier))
            // Content text (`.current`) is read when a view is built, so rebuild everything in the new language.
            .id(language)
            .onChange(of: languageChoice) { _ in
                if remindersOn {
                    Task { await PracticeReminders.schedule(minutesAfterMidnight: reminderMinutes) }
                }
            }
    }

    @ViewBuilder private var content: some View {
        if onboarded {
            TabView(selection: $tab) {
                NavStack { HomeView() }
                    .tabItem { Label("Home", systemImage: "house") }
                    .tag(Tab.home)

                NavStack { LessonListView() }
                    .tabItem { Label("Lessons", systemImage: "list.bullet.rectangle") }
                    .tag(Tab.lessons)

                NavStack { HistoryView() }
                    .tabItem { Label("History", systemImage: "clock") }
                    .tag(Tab.history)

                NavStack { SettingsView() }
                    .tabItem { Label("Settings", systemImage: "gearshape") }
                    .tag(Tab.settings)
            }
        } else {
            OnboardingView { onboarded = true }
        }
    }
}

#Preview {
    RootView()
        .environmentObject(AttemptStore(file: FileManager.default.temporaryDirectory.appendingPathComponent("preview.json")))
}
