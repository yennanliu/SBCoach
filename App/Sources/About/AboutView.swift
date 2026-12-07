import SwiftUI

struct AboutView: View {
    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        return "\(short) (\(build))"
    }

    var body: some View {
        List {
            Section {
                SafetyNotice()
            }
            Section {
                Label("Everything stays on this device: your profile, scores and sensor recordings. SBCoach has no account, no server and no analytics. Only YouTube videos need the internet, and they are played by YouTube.", systemImage: "lock.shield")
            } header: {
                Text("Privacy")
            }
            Section {
                Label("Lesson videos belong to their YouTube creators and are played with the official YouTube player.", systemImage: "play.rectangle")
            } header: {
                Text("Videos")
            }
            Section {
                LabeledContent("Version", value: version)
            }
        }
        .navigationTitle("About")
    }
}
