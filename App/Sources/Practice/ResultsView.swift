import Charts
import SBCoachKit
import SwiftData
import SwiftUI

/// Score, the one thing to fix, the numbers, the edge-angle chart and the turn path.
struct ResultsView: View {
    let lesson: Lesson
    let outcome: PracticeOutcome
    let onTryAgain: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Query private var attempts: [AttemptRecord]

    private var result: DrillResult { outcome.result }

    var body: some View {
        let progress = LessonProgress(catalog: .bundled, attempts: attempts.map(\.outcome))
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
                    LabeledContent(metric.name.current) {
                        Text(metric.formatted).monospacedDigit()
                    }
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
                SelfCheckSection(record: outcome.record, result: result)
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
            Circle().stroke(.quaternary, lineWidth: 10)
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

/// Edge angle over time, with each edge segment shaded in its color.
struct EdgeChart: View {
    let ride: RideAnalysis

    var body: some View {
        Chart {
            ForEach(Array(ride.segments.enumerated()), id: \.offset) { _, segment in
                if segment.edge != .flat {
                    RectangleMark(xStart: .value("Start", segment.start), xEnd: .value("End", segment.end))
                        .foregroundStyle(segment.edge.color.opacity(0.15))
                }
            }
            ForEach(ride.samples.every(5), id: \.t) { sample in
                LineMark(x: .value("Time", sample.t), y: .value("Edge angle", sample.roll))
                    .foregroundStyle(.primary)
            }
            RuleMark(y: .value("Level", 0)).foregroundStyle(.secondary.opacity(0.5))
        }
        .chartXAxisLabel("s")
        .chartYAxisLabel("°")
    }
}

/// Top-down sketch of the ride (constant-speed assumption): shows the turn shape.
struct PathChart: View {
    let ride: RideAnalysis

    var body: some View {
        let points = HeadingPath.points(ride.samples)
        let xs = points.map(\.x), ys = points.map(\.y)
        let span = max((xs.max() ?? 1) - (xs.min() ?? 0), (ys.max() ?? 1) - (ys.min() ?? 0), 1) / 2 * 1.1
        let cx = ((xs.max() ?? 0) + (xs.min() ?? 0)) / 2, cy = ((ys.max() ?? 0) + (ys.min() ?? 0)) / 2
        Chart(points, id: \.t) { point in
            LineMark(x: .value("x", point.x), y: .value("y", point.y))
                .foregroundStyle(Color.accentColor)
                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
        }
        .chartXScale(domain: (cx - span)...(cx + span))
        .chartYScale(domain: (cy - span)...(cy + span))
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: .infinity)
    }
}
