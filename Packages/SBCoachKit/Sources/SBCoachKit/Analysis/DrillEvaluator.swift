import Foundation

/// Scores a ride against a lesson's drill. Pure rules: no ML.
public enum DrillEvaluator {
    public static func evaluate(_ drill: DrillSpec, _ ride: RideAnalysis) -> DrillResult {
        switch drill.kind {
        case .steady: steady(ride, seconds: drill.seconds ?? 5, tolerance: drill.toleranceDeg ?? 3)
        case .edgeHold: edgeHold(ride, seconds: drill.seconds ?? 1, bothEdges: drill.bothEdges ?? false)
        case .rocking: rocking(ride, reps: drill.reps ?? 10)
        case .edgeChange: edgeChange(ride, reps: drill.reps ?? 6)
        case .cTurn: cTurn(ride, reps: drill.reps ?? 1)
        case .sTurn: sTurn(ride, reps: drill.reps ?? 4)
        case .pivot: pivot(ride)
        }
    }

    // MARK: - Drills

    /// Longest stretch with |roll| ≤ tolerance.
    static func steady(_ ride: RideAnalysis, seconds: Double, tolerance: Double) -> DrillResult {
        var longest = 0.0
        var start: Double?
        for sample in ride.samples {
            if abs(sample.roll) <= tolerance {
                let s = start ?? sample.t
                start = s
                longest = max(longest, sample.t - s)
            } else {
                start = nil
            }
        }
        return DrillResult(
            score: longest / seconds, passed: longest >= seconds,
            metrics: [Metric(Name.levelTime, longest, unit: "s", target: seconds)],
            tip: ride.duration < seconds ? .rideLonger : .keepLevel)
    }

    /// Longest hold on the toe and heel edges.
    static func edgeHold(_ ride: RideAnalysis, seconds: Double, bothEdges: Bool) -> DrillResult {
        let toe = ride.edgeSegments(.toe).map(\.duration).max() ?? 0
        let heel = ride.edgeSegments(.heel).map(\.duration).max() ?? 0
        let metrics = [Metric(Name.toeHold, toe, unit: "s", target: seconds),
                       Metric(Name.heelHold, heel, unit: "s", target: seconds)]
        if bothEdges {
            let score = (min(toe / seconds, 1) + min(heel / seconds, 1)) / 2
            return DrillResult(score: score, passed: toe >= seconds && heel >= seconds, metrics: metrics,
                               tip: toe < heel ? .moreToe : .moreHeel)
        }
        let best = max(toe, heel)
        return DrillResult(score: best / seconds, passed: best >= seconds, metrics: metrics, tip: .holdEdgeLonger)
    }

    /// Heel ↔ toe alternations.
    static func rocking(_ ride: RideAnalysis, reps: Int) -> DrillResult {
        let count = ride.edgeChanges.count
        let (toe, heel) = peaks(ride.segments)
        return DrillResult(
            score: Double(count) / Double(reps), passed: count >= reps,
            metrics: [Metric(Name.alternations, Double(count), unit: "×", target: Double(reps)),
                      Metric(Name.toePeak, toe, unit: "°"), Metric(Name.heelPeak, heel, unit: "°")],
            tip: weakerSideTip(toe: toe, heel: heel) ?? .deeperEdge)
    }

    /// Smooth edge changes (transition time within the profile window).
    static func edgeChange(_ ride: RideAnalysis, reps: Int) -> DrillResult {
        let changes = ride.edgeChanges
        let smooth = changes.filter(\.isSmooth).count
        let average = changes.isEmpty ? 0 : changes.map(\.transitionSec).reduce(0, +) / Double(changes.count)
        // Tip from the edge changes that were not smooth: mostly too slow, or mostly too fast.
        // If all were smooth, there were just too few of them.
        let rough = changes.filter { !$0.isSmooth }
        let tooSlow = rough.filter { $0.transitionSec > ride.profile.edgeChangeMaxSec }.count
        let tip: Tip = changes.isEmpty ? .deeperEdge
            : rough.isEmpty ? .rideLonger
            : tooSlow * 2 >= rough.count ? .quickerEdgeChange : .smootherEdgeChange
        return DrillResult(
            score: Double(smooth) / Double(reps), passed: smooth >= reps,
            metrics: [Metric(Name.smoothChanges, Double(smooth), unit: "×", target: Double(reps)),
                      Metric(Name.allChanges, Double(changes.count), unit: "×"),
                      Metric(Name.transition, average, unit: "s")],
            tip: tip)
    }

    /// Complete turns on one edge: enough heading change and a solid edge angle.
    static func cTurn(_ ride: RideAnalysis, reps: Int) -> DrillResult {
        let profile = ride.profile
        let turns = ride.turns(minHeading: profile.cTurnMinHeadingDeg)
        let edgeSegments = ride.segments.filter { $0.edge != .flat }
        let bestHeading = edgeSegments.map { abs($0.headingChange) }.max() ?? 0
        let bestPeak = edgeSegments.map { abs($0.peakRoll) }.max() ?? 0

        let completion = min(bestHeading / profile.cTurnMinHeadingDeg, 1)
        let depth = min(bestPeak / profile.targetPeakDeg, 1)
        let passed = turns.count >= reps
        return DrillResult(
            score: passed ? max(0.8, 0.6 * completion + 0.4 * depth) : 0.6 * completion + 0.4 * depth,
            passed: passed,
            metrics: [Metric(Name.turns, Double(turns.count), unit: "×", target: Double(reps)),
                      Metric(Name.bestTurn, bestHeading, unit: "°", target: profile.cTurnMinHeadingDeg),
                      Metric(Name.peakEdge, bestPeak, unit: "°", target: profile.targetPeakDeg)],
            tip: depth < completion ? .deeperEdge : .holdEdgeLonger)
    }

    /// Linked turns: count, rhythm (variation of turn durations) and heel/toe symmetry.
    static func sTurn(_ ride: RideAnalysis, reps: Int) -> DrillResult {
        let chain = longestLinkedChain(ride)
        let linked = chain.count
        let durations = chain.map(\.duration)
        let cv = coefficientOfVariation(durations)
        let (toe, heel) = peaks(chain)
        let ratio = toe > 0 ? heel / toe : 0

        let countScore = min(Double(linked) / Double(reps), 1)
        let rhythmScore = linked < 2 ? 0 : 1 - clamp((cv - 0.25) / 0.25)
        let symmetryScore = ratio == 0 ? 0 : 1 - clamp((abs(log(ratio)) - log(1.3)) / 0.45)
        let passed = linked >= reps && cv <= 0.25 && (0.7...1.3).contains(ratio)

        let tip: Tip
        if countScore < 1 { tip = .linkTurns }
        else if symmetryScore < rhythmScore { tip = weakerSideTip(toe: toe, heel: heel) ?? .steadyRhythm }
        else { tip = .steadyRhythm }

        return DrillResult(
            score: 0.5 * countScore + 0.25 * rhythmScore + 0.25 * symmetryScore, passed: passed,
            metrics: [Metric(Name.linkedTurns, Double(linked), unit: "×", target: Double(reps)),
                      Metric(Name.rhythm, cv * 100, unit: "%", target: 25),
                      Metric(Name.toePeak, toe, unit: "°"), Metric(Name.heelPeak, heel, unit: "°")],
            tip: tip)
    }

    /// Biggest heading change within any 1-second window.
    static func pivot(_ ride: RideAnalysis) -> DrillResult {
        let target = 45.0
        var best = 0.0
        var windowStart = 0
        let samples = ride.samples
        for end in samples.indices {
            while samples[end].t - samples[windowStart].t > 1 { windowStart += 1 }
            let window = samples[windowStart...end].map(\.heading)
            best = max(best, (window.max() ?? 0) - (window.min() ?? 0))
        }
        return DrillResult(score: best / target, passed: best >= target,
                           metrics: [Metric(Name.pivot, best, unit: "°", target: target)], tip: .turnShoulders)
    }

    // MARK: - Helpers

    /// The longest run of turns on alternating edges, each joined by an edge change.
    static func longestLinkedChain(_ ride: RideAnalysis) -> [EdgeSegment] {
        let minHeading = ride.profile.sTurnMinHeadingDeg
        var best: [EdgeSegment] = []
        var current: [EdgeSegment] = []
        var flatGap = 0.0
        for segment in ride.segments {
            if segment.edge == .flat { flatGap += segment.duration; continue }
            let isTurn = abs(segment.headingChange) >= minHeading
            if isTurn, let last = current.last, last.edge != segment.edge, flatGap <= RideAnalysis.maxFlatGapSec {
                current.append(segment)
            } else {
                current = isTurn ? [segment] : []
            }
            if current.count > best.count { best = current }
            flatGap = 0
        }
        return best
    }

    /// Average peak angle on each side, as positive degrees.
    static func peaks(_ segments: [EdgeSegment]) -> (toe: Double, heel: Double) {
        func average(_ edge: BoardEdge) -> Double {
            let values = segments.filter { $0.edge == edge }.map { abs($0.peakRoll) }
            return values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count)
        }
        return (average(.toe), average(.heel))
    }

    static func weakerSideTip(toe: Double, heel: Double) -> Tip? {
        guard toe > 0 || heel > 0 else { return nil }
        if heel < toe * 0.7 { return .moreHeel }
        if toe < heel * 0.7 { return .moreToe }
        return nil
    }

    static func coefficientOfVariation(_ values: [Double]) -> Double {
        guard values.count >= 2 else { return 0 }
        let mean = values.reduce(0, +) / Double(values.count)
        guard mean > 0 else { return 0 }
        let variance = values.map { ($0 - mean) * ($0 - mean) }.reduce(0, +) / Double(values.count)
        return variance.squareRoot() / mean
    }

    static func clamp(_ x: Double) -> Double { min(max(x, 0), 1) }

    /// Metric names.
    enum Name {
        static let levelTime = LocalizedText(en: "Longest level time", zhTW: "最長水平時間")
        static let toeHold = LocalizedText(en: "Longest toe-edge hold", zhTW: "前刃最長維持")
        static let heelHold = LocalizedText(en: "Longest heel-edge hold", zhTW: "後刃最長維持")
        static let alternations = LocalizedText(en: "Heel ↔ toe switches", zhTW: "前後刃切換次數")
        static let toePeak = LocalizedText(en: "Toe-edge angle", zhTW: "前刃角度")
        static let heelPeak = LocalizedText(en: "Heel-edge angle", zhTW: "後刃角度")
        static let smoothChanges = LocalizedText(en: "Smooth edge changes", zhTW: "平順換刃次數")
        static let allChanges = LocalizedText(en: "All edge changes", zhTW: "全部換刃次數")
        static let transition = LocalizedText(en: "Average time flat", zhTW: "平均平板時間")
        static let turns = LocalizedText(en: "Complete turns", zhTW: "完整轉彎數")
        static let bestTurn = LocalizedText(en: "Biggest turn", zhTW: "最大轉彎角度")
        static let peakEdge = LocalizedText(en: "Deepest edge angle", zhTW: "最大立刃角度")
        static let linkedTurns = LocalizedText(en: "Linked turns", zhTW: "連續轉彎數")
        static let rhythm = LocalizedText(en: "Rhythm variation", zhTW: "節奏變異")
        static let pivot = LocalizedText(en: "Fastest pivot (1 s)", zhTW: "最快轉向（1 秒內）")
    }
}
