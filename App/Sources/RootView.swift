import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack {
                Text("Lessons coming soon")
                    .navigationTitle("Lessons")
            }
            .tabItem { Label("Lessons", systemImage: "list.bullet.rectangle") }

            NavigationStack {
                Text("No sessions yet")
                    .navigationTitle("History")
            }
            .tabItem { Label("History", systemImage: "clock") }
        }
    }
}

#Preview {
    RootView()
}
