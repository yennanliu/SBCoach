import SBCoachKit
import SwiftUI

/// What the skateboard trains for snowboarding, what it can't, and how to start on snow.
struct SnowGuideView: View {
    private let guide = SnowGuide.bundled

    var body: some View {
        List {
            Section {
                ForEach(guide.transfers.current, id: \.self) { item in
                    Label(item, systemImage: "checkmark.circle")
                }
            } header: {
                Text("Trains on a skateboard")
            }

            Section {
                ForEach(guide.doesNotTransfer.current, id: \.self) { item in
                    Label(item, systemImage: "snowflake")
                }
            } header: {
                Text("Only on snow")
            } footer: {
                Text("The skateboard trains your body and rhythm. Edges, skidding and speed control still need time on snow.")
            }

            FirstDayOnSnowSection()
        }
        .navigationTitle("From skateboard to snow")
        .navigationBarTitleDisplayMode(.inline)  // the large title doesn't fit on a phone
    }
}

/// Steps for the first day back on snow. Also shown on the S-turn lesson once it's passed.
struct FirstDayOnSnowSection: View {
    var body: some View {
        Section("First day on snow") {
            ForEach(Array(SnowGuide.bundled.firstDayOnSnow.current.enumerated()), id: \.offset) { index, step in
                Label {
                    Text(step)
                } icon: {
                    Text("\(index + 1)").font(.callout.monospacedDigit().bold()).foregroundStyle(.tint)
                }
            }
        }
    }
}
