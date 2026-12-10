import SBCoachKit
import SwiftUI

// Small charts drawn with paths. Swift Charts needs iOS 16, and these few charts need little of it.

/// Maps data coordinates into a rectangle (y grows upward).
private struct Plot {
    let rect: CGRect
    let x: ClosedRange<Double>
    let y: ClosedRange<Double>

    func point(_ px: Double, _ py: Double) -> CGPoint {
        let fx = x.upperBound > x.lowerBound ? (px - x.lowerBound) / (x.upperBound - x.lowerBound) : 0.5
        let fy = y.upperBound > y.lowerBound ? (py - y.lowerBound) / (y.upperBound - y.lowerBound) : 0.5
        return CGPoint(x: rect.minX + fx * rect.width, y: rect.maxY - fy * rect.height)
    }

    func line(_ points: [(Double, Double)]) -> Path {
        Path { path in
            for (i, p) in points.enumerated() {
                let point = point(p.0, p.1)
                if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
        }
    }
}

private func padded(_ values: [Double], minimumSpan: Double) -> ClosedRange<Double> {
    let low = values.min() ?? 0, high = values.max() ?? 0
    let pad = max((high - low) * 0.1, (minimumSpan - (high - low)) / 2, 0)
    return (low - pad)...(high + pad)
}

/// Score of each try over time, 0–100, passed tries in green.
struct ScoreTrend: View {
    let attempts: [AttemptRecord]

    var body: some View {
        let sorted = attempts.sorted { $0.date < $1.date }
        let times = sorted.map { $0.date.timeIntervalSince1970 }
        GeometryReader { geometry in
            let plot = Plot(rect: CGRect(origin: .zero, size: geometry.size).insetBy(dx: 6, dy: 6),
                            x: (times.min() ?? 0)...(times.max() ?? 1), y: 0...100)
            ZStack {
                ForEach([0.0, 50, 100], id: \.self) { level in
                    plot.line([(plot.x.lowerBound, level), (plot.x.upperBound, level)])
                        .stroke(Color.secondary.opacity(0.2), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                }
                plot.line(zip(times, sorted).map { ($0, Double($1.score ?? 0)) })
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                ForEach(Array(zip(times, sorted).enumerated()), id: \.offset) { _, item in
                    Circle()
                        .fill(item.1.passed ? Color.green : Color.accentColor)
                        .frame(width: 8, height: 8)
                        .position(plot.point(item.0, Double(item.1.score ?? 0)))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Score trend"))
        .accessibilityValue(Text(sorted.compactMap(\.score).map(String.init).joined(separator: ", ")))
    }
}

/// Edge angle over time, with each edge segment shaded in its color.
struct EdgeChart: View {
    let ride: RideAnalysis

    var body: some View {
        let samples = ride.samples.every(5)
        let rolls = samples.map(\.roll)
        let t0 = samples.first?.t ?? 0, t1 = max(samples.last?.t ?? 1, t0 + 1)
        let y = padded(rolls + [0], minimumSpan: 20)
        VStack(alignment: .leading, spacing: 4) {
            GeometryReader { geometry in
                let plot = Plot(rect: CGRect(origin: .zero, size: geometry.size), x: t0...t1, y: y)
                ZStack(alignment: .topLeading) {
                    ForEach(Array(ride.segments.enumerated()), id: \.offset) { _, segment in
                        if segment.edge != .flat {
                            let a = plot.point(segment.start, y.upperBound), b = plot.point(segment.end, y.lowerBound)
                            Rectangle()
                                .fill(segment.edge.color.opacity(0.15))
                                .frame(width: max(b.x - a.x, 1), height: b.y - a.y)
                                .offset(x: a.x, y: a.y)
                        }
                    }
                    plot.line([(t0, 0), (t1, 0)]).stroke(Color.secondary.opacity(0.5), lineWidth: 1)
                    plot.line(samples.map { ($0.t, $0.roll) })
                        .stroke(Color.primary, style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))
                }
            }
            HStack {
                Text(verbatim: "\(Int(y.lowerBound.rounded()))° … \(Int(y.upperBound.rounded()))°")
                Spacer()
                Text(verbatim: "\(Int(ride.duration.rounded())) s")
            }
            .font(.caption2.monospacedDigit())
            .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Edge angle"))
        .accessibilityValue(Text("From \(Int(rolls.min()?.rounded() ?? 0))° to \(Int(rolls.max()?.rounded() ?? 0))° over \(Int(ride.duration.rounded())) seconds, \(ride.edgeChanges.count) edge changes"))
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
        GeometryReader { geometry in
            let plot = Plot(rect: CGRect(origin: .zero, size: geometry.size),
                            x: (cx - span)...(cx + span), y: (cy - span)...(cy + span))
            plot.line(points.map { ($0.x, $0.y) })
                .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Turn path"))
        .accessibilityValue(Text("\(ride.edgeChanges.count) edge changes over \(Int(ride.duration.rounded())) seconds"))
    }
}
