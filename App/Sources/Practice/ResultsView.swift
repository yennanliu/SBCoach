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
                        .frame(width: 108, height: 108)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(result.passed ? "Passed" : "Keep practicing")
                            .font(.system(.title, design: .rounded).weight(.heavy))
                            .foregroundColor(result.passed ? .green : Theme.sunset)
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
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: result.passed ? "hand.thumbsup.fill" : "lightbulb.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(result.passed ? AnyShapeStyle(Color.green) : AnyShapeStyle(Theme.gradient)))
                    Text(result.tip.text.current)
                        .font(.body.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)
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
                Button(action: onTryAgain) {
                    Label("Try again", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(.primary)
                .accessibilityLabel(Text("Try again"))
                .cardRow()
                Button("Done") { dismiss() }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .cardRow()
            }
        }
        .onAppear { if result.passed { Haptics.success() } }
    }
}

private struct ScoreRing: View {
    let score: Int
    let passed: Bool

    var body: some View {
        ZStack {
            if passed { Sparkles() }
            GradientRing(progress: Double(score) / 100, lineWidth: 12,
                         colors: passed ? [.green, .mint] : [Theme.sunrise, Theme.sunset]) {
                Text("\(score)").font(.system(size: 38, weight: .heavy, design: .rounded).monospacedDigit())
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Score \(score) of 100"))
    }
}

/// A burst of small stars around the score ring on a pass. Still when Reduce Motion is on.
private struct Sparkles: View {
    @State private var burst = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                Image(systemName: "sparkle")
                    .font(.system(size: i % 2 == 0 ? 14 : 10, weight: .bold))
                    .foregroundColor(i % 2 == 0 ? Theme.sunrise : .green)
                    .offset(y: burst ? -72 : -30)
                    .rotationEffect(.degrees(Double(i) * 45))
                    .opacity(burst ? 0.9 : 0)
            }
        }
        .accessibilityHidden(true)
        .onAppear {
            if reduceMotion { burst = true } else { withAnimation(.spring(response: 0.7, dampingFraction: 0.55).delay(0.3)) { burst = true } }
        }
    }
}
