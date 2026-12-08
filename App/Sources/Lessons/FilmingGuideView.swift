import SBCoachKit
import SwiftUI

/// How to film a run and what to look for: the posture checks a phone under the board can't make.
struct FilmingGuideView: View {
    private let guide = FilmingGuide.bundled

    var body: some View {
        List {
            Section("Set up the camera") {
                ForEach(Array(guide.setup.current.enumerated()), id: \.offset) { index, step in
                    Label {
                        Text(step)
                    } icon: {
                        Text("\(index + 1)").font(.callout.monospacedDigit().bold()).foregroundStyle(.tint)
                    }
                }
            }
            checks("From the front", guide.front)
            checks("From the side", guide.side)
        }
        .navigationTitle("Film yourself")
    }

    private func checks(_ title: LocalizedStringKey, _ items: [FilmingGuide.Check]) -> some View {
        Section(title) {
            ForEach(items, id: \.self) { check in
                VStack(alignment: .leading, spacing: 4) {
                    Text(check.title.current).font(.headline)
                    Label(check.good.current, systemImage: "checkmark.circle").foregroundStyle(.green)
                    Label(check.fix.current, systemImage: "arrow.uturn.right").foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
            }
        }
    }
}
