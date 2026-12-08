import Charts
import SBCoachKit
import SwiftData
import SwiftUI

/// Past attempts per lesson: score trend, each try, and its raw recording.
struct HistoryView: View {
    @Query(sort: \AttemptRecord.date, order: .reverse) private var attempts: [AttemptRecord]
    private let catalog = LessonCatalog.bundled

    var body: some View {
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
                ContentUnavailableView("No sessions yet", systemImage: "clock",
                                       description: Text("Practice a lesson to see your scores here."))
            }
        }
        .navigationTitle("History")
    }
}

private struct ScoreTrend: View {
    let attempts: [AttemptRecord]

    var body: some View {
        Chart(attempts) { attempt in
            LineMark(x: .value("Date", attempt.date), y: .value("Score", attempt.score ?? 0))
            PointMark(x: .value("Date", attempt.date), y: .value("Score", attempt.score ?? 0))
                .foregroundStyle(attempt.passed ? Color.green : Color.accentColor)
        }
        .chartYScale(domain: 0...100)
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
               FileManager.default.fileExists(atPath: SessionFiles.url(for: name).path()) {
                ShareLink(item: SessionFiles.url(for: name)) {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("Share recording")
            }
        }
    }
}
