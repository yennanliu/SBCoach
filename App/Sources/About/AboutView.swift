import SwiftUI

/// Web pages from site/, published by .github/workflows/pages.yml. The App Store listing links the same
/// pages (fastlane/metadata/*/privacy_url.txt, support_url.txt).
enum AppLinks {
    static let privacyPolicy = URL(string: "https://yennanliu.github.io/SBCoach/privacy.html")!
    static let support = URL(string: "https://yennanliu.github.io/SBCoach/support.html")!
}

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
                Link(destination: AppLinks.privacyPolicy) {
                    Label("Privacy policy", systemImage: "hand.raised")
                }
            } header: {
                Text("Privacy")
            }
            Section {
                Label("Lesson videos belong to their YouTube creators and are played with the official YouTube player.", systemImage: "play.rectangle")
            } header: {
                Text("Videos")
            }
            Section {
                Link(destination: AppLinks.support) {
                    Label("Help & feedback", systemImage: "questionmark.circle")
                }
                ValueRow("Version", value: version)
            }
        }
        .navigationTitle("About")
    }
}
