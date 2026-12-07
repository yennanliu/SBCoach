import SwiftUI

struct RootView: View {
    @AppStorage(SettingsKey.onboarded) private var onboarded = false

    var body: some View {
        if onboarded {
            TabView {
                NavigationStack { LessonListView() }
                    .tabItem { Label("Lessons", systemImage: "list.bullet.rectangle") }

                NavigationStack {
                    Text("No sessions yet")
                        .navigationTitle("History")
                }
                .tabItem { Label("History", systemImage: "clock") }

                NavigationStack { SettingsView() }
                    .tabItem { Label("Settings", systemImage: "gearshape") }
            }
        } else {
            OnboardingView { onboarded = true }
        }
    }
}

#Preview {
    RootView()
        .modelContainer(for: AttemptRecord.self, inMemory: true)
}
