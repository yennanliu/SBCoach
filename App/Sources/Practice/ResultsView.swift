import SBCoachKit
import SwiftUI

/// Score, the one thing to fix, the numbers, the edge-angle chart and the turn path.
struct ResultsView: View {
    let lesson: Lesson
    let outcome: PracticeOutcome
    let onTryAgain: () -> Void

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: AttemptStore

    private var result: DrillResult { outcome.result }

    var body: some View {
        let progress = LessonProgress(catalog: .bundled, attempts: store.outcomes)
        List {
            Section {
                HStack(spacing: 20) {
                    ScoreRing(score: result.score, passed: result.passed)
                        .frame(width: 96, height: 96)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(result.passed ? "Passed" : "Keep practicing")
                            .font(.title2.bold())
                            .foregroundStyle(result.passed ? .green : .primary)
                        Text("Passes in your last 3 tries: \(progress.recentPasses(lesson)) of \(LessonProgress.required) needed")
                            .font(.subheadline).foregroundStyle(.secondary)
                        if progress.isPassed(lesson) {
                            Label("Lesson complete", systemImage: "checkmark.seal.fill")
                                .font(.subheadline.bold()).foregroundStyle(.green)
                        }
                    }
                }
                .padding(.vertical, 8)
            }

            Section("Focus on") {
                Label(result.tip.text.current, systemImage: result.passed ? "hand.thumbsup.fill" : "lightbulb.fill")
            }

            Section("Details") {
                ForEach(Array(result.metrics.enumerated()), id: \.offset) { _, metric in
                    ValueRow(verbatim: metric.name.current, value: metric.formatted)
                        .monospacedDigit()
                }
            }

            Section {
                EdgeChart(ride: outcome.ride).frame(height: 180)
            } header: {
                Text("Edge angle")
            } footer: {
                Text("Orange = toe edge, blue = heel edge.")
            }

            Section("Turn path") {
                PathChart(ride: outcome.ride).frame(height: 220)
            }

            if lesson.track == .snowboard {
                SelfCheckSection(recordID: outcome.recordID, result: result)
            }

            Section {
                Button("Try again", action: onTryAgain)
                Button("Done") { dismiss() }
            }
        }
    }
}

private struct ScoreRing: View {
    let score: Int
    let passed: Bool

    var body: some View {
        ZStack {
            Circle().stroke(Color.secondary.opacity(0.2), lineWidth: 10)
            Circle()
                .trim(from: 0, to: CGFloat(score) / 100)
                .stroke(passed ? Color.green : Color.accentColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(score)").font(.title.bold().monospacedDigit())
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Score \(score) of 100"))
    }
}
