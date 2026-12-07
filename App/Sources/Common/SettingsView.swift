import SwiftUI

struct SettingsView: View {
    var body: some View {
        Form {
            ProfileForm()
            Section {
                NavigationLink("Phone placement guide") { MountGuideView() }
                NavigationLink("Sensor check") { SensorCheckView() }
            } footer: {
                Text("Sensor check shows the live edge angle and records raw sensor data.")
            }
            Section {
                NavigationLink("About & privacy") { AboutView() }
            }
        }
        .navigationTitle("Settings")
    }
}
