import SBCoachKit
import SwiftUI

/// Past attempts per lesson: score trend, each try, and its raw recording.
struct HistoryView: View {
    @EnvironmentObject private var store: AttemptStore
    private let catalog = LessonCatalog.bundled

    var body: some View {
        let attempts = store.attempts
        let byLesson = Dictionary(grouping: attempts, by: \.lessonId)
        List {
            ForEach(catalog.lessons.filter { byLesson[$0.id] != nil }) { lesson in
                let tries = byLesson[lesson.id] ?? []
                Section {
                    let scored = tries.filter { $0.score != nil }
                    if scored.count >= 2 {
                        ScoreTrend(attempts: scored).frame(height: 100)
                    }
                    ForEach(tries) { AttemptRow(attempt: $0) }
                } header: {
                    HStack {
                        Text("\(lesson.id) · \(lesson.title.current)")
                        Spacer()
                        if let best = tries.compactMap(\.score).max() {
                            Text("Best \(best)").monospacedDigit()
                        }
                    }
                }
            }
        }
        .overlay {
            if attempts.isEmpty {
                EmptyStateView(title: "No sessions yet", systemImage: "clock",
                               message: "Practice a lesson to see your scores here.")
            }
        }
        .navigationTitle("History")
    }
}

private struct AttemptRow: View {
    let attempt: AttemptRecord

    var body: some View {
        HStack {
            Image(systemName: attempt.passed ? "checkmark.circle.fill" : "xmark.circle")
                .foregroundStyle(attempt.passed ? .green : .secondary)
            VStack(alignment: .leading) {
                Text(attempt.date, format: .dateTime.month().day().hour().minute())
                Group {
                    if let score = attempt.score { Text("\(score) / 100") } else { Text("Marked as done") }
                }
                .font(.caption).foregroundStyle(.secondary)
                if let answers = attempt.selfCheck {
                    Text("Self-check \(answers.count) of \(SelfCheckItem.allCases.count)")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if let name = attempt.csvFileName,
               FileManager.default.fileExists(atPath: SessionFiles.url(for: name).path) {
                ShareButton(url: SessionFiles.url(for: name)) {
                    Image(systemName: "square.and.arrow.up")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Share recording")
            }
        }
    }
}
