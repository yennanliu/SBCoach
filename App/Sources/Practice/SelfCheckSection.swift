import SBCoachKit
import SwiftUI

/// "How did it feel?": the rider's yes/no answers, saved with the attempt.
/// Where the phone measured the same thing, its answer is shown too, so the rider sees where they disagree.
struct SelfCheckSection: View {
    let recordID: AttemptRecord.ID
    let result: DrillResult

    @EnvironmentObject private var store: AttemptStore

    var body: some View {
        Section {
            ForEach(SelfCheckItem.allCases, id: \.self) { item in
                VStack(alignment: .leading, spacing: 4) {
                    Toggle(item.text.current, isOn: binding(item))
                    if let phone = item.phoneVerdict(result) {
                        let disagree = isOn(item) && !phone
                        Label(phone ? "Phone: yes" : "Phone: not yet", systemImage: phone ? "iphone.gen3" : "iphone.gen3.slash")
                            .font(.caption)
                            .foregroundStyle(disagree ? .orange : .secondary)
                    }
                }
            }
            NavigationLink {
                FilmingGuideView()
            } label: {
                Label("Not sure? Film yourself", systemImage: "video")
            }
        } header: {
            Text("How did it feel?")
        } footer: {
            Text("Answer for this run. The phone can only judge a few of these; the rest only you can tell.")
        }
    }

    private func isOn(_ item: SelfCheckItem) -> Bool {
        store.record(recordID)?.selfCheck?.contains(item.rawValue) ?? false
    }

    private func binding(_ item: SelfCheckItem) -> Binding<Bool> {
        Binding {
            isOn(item)
        } set: { on in
            var answers = Set(store.record(recordID)?.selfCheck ?? [])
            if on { answers.insert(item.rawValue) } else { answers.remove(item.rawValue) }
            store.setSelfCheck(answers, for: recordID)
        }
    }
}
