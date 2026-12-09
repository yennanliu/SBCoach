import Foundation

/// Scores a ride against a lesson's drill. Pure rules: no ML.
public enum DrillEvaluator {
    public static func evaluate(_ drill: DrillSpec, _ ride: RideAnalysis) -> DrillResult {
        switch drill.kind {
        case .steady: steady(ride, seconds: drill.seconds ?? 5, tolerance: drill.toleranceDeg ?? 3)
        case .stance: stance(ride, seconds: drill.seconds ?? 10)
        case .edgeHold: edgeHold(ride, seconds: drill.seconds ?? 1, bothEdges: drill.bothEdges ?? false)
        case .rocking: rocking(ride, reps: drill.reps ?? 10)
        case .edgeChange: edgeChange(ride, reps: drill.reps ?? 6)
        case .cTurn: cTurn(ride, reps: drill.reps ?? 1)
        case .sTurn: sTurn(ride, reps: drill.reps ?? 4, noFootDown: drill.noFootDown ?? false)
        case .pivot: pivot(ride)
        case .radiusLadder: radiusLadder(ride, reps: drill.reps ?? 9)
        case .figure8: figure8(ride)
        case .ticTac: ticTac(ride, reps: drill.reps ?? 10)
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

    /// The basic stance, held for `seconds`: the best stretch of that length, judged on how far the weight sits
    /// off centre heel ↔ toe (average edge angle) and how much the board wobbles (its spread).
    /// The phone can't see where the feet are on the deck: that part is the rider's to check.
    static func stance(_ ride: RideAnalysis, seconds: Double) -> DrillResult {
        let samples = ride.samples
        // Prefix sums of roll and roll², so each window's mean and spread are O(1).
        var sum = [0.0], squares = [0.0]
        for s in samples {
            sum.append(sum.last! + s.roll)
            squares.append(squares.last! + s.roll * s.roll)
        }
        var best: (mean: Double, spread: Double, badness: Double)?
        var end = 0
        for start in samples.indices {
            while end < samples.count && samples[end].t - samples[start].t < seconds { end += 1 }
            guard end < samples.count else { break }
            let n = Double(end - start + 1)
            let mean = (sum[end + 1] - sum[start]) / n
            let spread = max((squares[end + 1] - squares[start]) / n - mean * mean, 0).squareRoot()
            // How far from passing: at most 1 means both limits are met.
            let badness = max(abs(mean) / stanceMaxOffDeg, spread / stanceMaxWobbleDeg)
            if badness < best?.badness ?? .infinity { best = (mean, spread, badness) }
        }
        guard let best else {
            return DrillResult(score: 0, passed: false,
                               metrics: [Metric(Name.balance, 0, unit: "°", target: stanceMaxOffDeg),
                                         Metric(Name.wobble, 0, unit: "°", target: stanceMaxWobbleDeg)],
                               tip: .rideLonger)
        }
        let passed = best.badness <= 1
        let off = abs(best.mean) / stanceMaxOffDeg, shaky = best.spread / stanceMaxWobbleDeg
        let tip: Tip = off > 1 && off >= shaky ? (best.mean > 0 ? .weightOffToes : .weightOffHeels) : .keepLevel
        return DrillResult(
            score: passed ? 1 : 1 / best.badness, passed: passed,
            metrics: [Metric(Name.balance, abs(best.mean), unit: "°", target: stanceMaxOffDeg),
                      Metric(Name.wobble, best.spread, unit: "°", target: stanceMaxWobbleDeg)],
            tip: tip)
    }

    /// Average edge angle allowed in the basic stance: further than this, the weight sits on the toes or heels.
    static let stanceMaxOffDeg = 2.0
    /// Spread of the edge angle allowed in the basic stance.
    static let stanceMaxWobbleDeg = 1.5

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
    /// With `noFootDown`, a push or foot down between two turns breaks the chain (when pushes can be known).
    static func sTurn(_ ride: RideAnalysis, reps: Int, noFootDown: Bool = false) -> DrillResult {
        let pushes = noFootDown ? ride.pushes : nil
        let chain = longestLinkedChain(ride, breaks: pushes?.map(\.start) ?? [])
        let linked = chain.count
        let durations = chain.map(\.duration)
        let cv = coefficientOfVariation(durations)
        let (toe, heel) = peaks(chain)
        let ratio = toe > 0 ? heel / toe : 0

        let countScore = min(Double(linked) / Double(reps), 1)
        let rhythmScore = linked < 2 ? 0 : 1 - clamp((cv - 0.25) / 0.25)
        let symmetryScore = ratio == 0 ? 0 : 1 - clamp((abs(log(ratio)) - log(1.3)) / 0.45)
        // Pushes after the first turn: the ones that split the ride (pushing off at the start is fine).
        let firstTurn = ride.turns(minHeading: ride.profile.sTurnMinHeadingDeg).first?.segment.start
        let midRide = pushes.map { list in list.filter { firstTurn != nil && $0.start > firstTurn! }.count }
        // Any foot down after the first turn fails "no foot down", even one after the chain ends.
        let passed = linked >= reps && cv <= 0.25 && (0.7...1.3).contains(ratio) && (midRide ?? 0) == 0

        let tip: Tip
        if countScore < 1 { tip = (midRide ?? 0) > 0 ? .feetOnBoard : .linkTurns }
        else if symmetryScore < rhythmScore { tip = weakerSideTip(toe: toe, heel: heel) ?? .steadyRhythm }
        else { tip = .steadyRhythm }

        var metrics = [Metric(Name.linkedTurns, Double(linked), unit: "×", target: Double(reps)),
                       Metric(Name.rhythm, cv * 100, unit: "%", target: 25),
                       Metric(Name.toePeak, toe, unit: "°"), Metric(Name.heelPeak, heel, unit: "°")]
        if let midRide { metrics.append(Metric(Name.footDowns, Double(midRide), unit: "×")) }
        return DrillResult(
            score: 0.5 * countScore + 0.25 * rhythmScore + 0.25 * symmetryScore, passed: passed,
            metrics: metrics, tip: tip)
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

    /// Turns that get tighter: split all turns, in order, into wide, medium and tight thirds.
    /// Each third's average turn must be at most `ladderStep` of the one before, with a steady rhythm inside.
    static func radiusLadder(_ ride: RideAnalysis, reps: Int) -> DrillResult {
        // Only closed turns: while recording, the last segment is still open and its duration is cut short,
        // which would make the final third look tighter than it is.
        let closed = ride.segments.last?.edge == .flat ? ride.segments : Array(ride.segments.dropLast())
        let turns = closed.filter { $0.edge != .flat && abs($0.headingChange) >= ride.profile.sTurnMinHeadingDeg }
        let sets = thirds(turns)
        let means = sets.map { set in set.isEmpty ? 0 : set.map(\.duration).reduce(0, +) / Double(set.count) }
        let rhythm = sets.map { coefficientOfVariation($0.map(\.duration)) }.max() ?? 0
        // How much each third shortened the turns: 1 = no change, 0.85 = 15 % shorter.
        let steps = [1, 2].map { i in means[i - 1] > 0 && means[i] > 0 ? means[i] / means[i - 1] : 1 }

        let countScore = min(Double(turns.count) / Double(reps), 1)
        let ladderScore = steps.map { clamp((1 - $0) / (1 - ladderStep)) }.reduce(0, +) / 2
        let rhythmScore = 1 - clamp((rhythm - ladderMaxCV) / ladderMaxCV)
        let passed = turns.count >= reps && steps.allSatisfy { $0 <= ladderStep } && rhythm <= ladderMaxCV

        let tip: Tip = countScore < 1 ? .rideLonger : ladderScore < 1 ? .tighterTurns : .evenWithinSets
        return DrillResult(
            score: 0.4 * countScore + 0.4 * ladderScore + 0.2 * rhythmScore, passed: passed,
            metrics: [Metric(Name.turns, Double(turns.count), unit: "×", target: Double(reps)),
                      Metric(Name.wideTurn, means[0], unit: "s"),
                      Metric(Name.mediumTurn, means[1], unit: "s"),
                      Metric(Name.tightTurn, means[2], unit: "s"),
                      Metric(Name.rhythm, rhythm * 100, unit: "%", target: ladderMaxCV * 100)],
            tip: tip)
    }

    /// Each third of a radius ladder must have turns at most this long, relative to the third before.
    static let ladderStep = 0.85
    /// Most rhythm variation allowed inside one third.
    static let ladderMaxCV = 0.3

    /// A full loop each way. Loops are called "bigger" and "smaller", not left and right:
    /// which way is toe side depends on the stance, which the phone doesn't know.
    static func figure8(_ ride: RideAnalysis) -> DrillResult {
        let (rise, drop) = biggestSwings(ride.samples.map(\.heading))
        let bigger = max(rise, drop), smaller = min(rise, drop)
        let (toe, heel) = peaks(ride.segments)
        let ratio = toe > 0 ? heel / toe : 0

        let loopScore = (min(bigger / figure8LoopDeg, 1) + min(smaller / figure8LoopDeg, 1)) / 2
        let symmetryScore = ratio == 0 ? 0 : 1 - clamp((abs(log(ratio)) - log(1.3)) / 0.45)
        let passed = smaller >= figure8LoopDeg && (0.7...1.3).contains(ratio)
        let tip: Tip = loopScore < 1 ? .fullLoops : weakerSideTip(toe: toe, heel: heel) ?? .fullLoops
        return DrillResult(
            score: 0.7 * loopScore + 0.3 * symmetryScore, passed: passed,
            metrics: [Metric(Name.biggerLoop, bigger, unit: "°", target: figure8LoopDeg),
                      Metric(Name.smallerLoop, smaller, unit: "°", target: figure8LoopDeg),
                      Metric(Name.toePeak, toe, unit: "°"), Metric(Name.heelPeak, heel, unit: "°")],
            tip: tip)
    }

    /// Heading change that counts as a full figure-8 loop (a little under 360°: riders cut the last bit).
    static let figure8LoopDeg = 300.0

    /// Quick nose swings: heading turning points at least `ticTacSwingDeg` apart, with an even beat.
    static func ticTac(_ ride: RideAnalysis, reps: Int) -> DrillResult {
        let points = turningPoints(ride.samples, minSwing: ticTacSwingDeg)
        let pairs = zip(points, points.dropFirst())
        let swings = points.count > 1 ? points.count - 1 : 0
        let sizes = pairs.map { abs($1.heading - $0.heading) }
        let beat = coefficientOfVariation(pairs.map { $1.t - $0.t })
        let average = sizes.isEmpty ? 0 : sizes.reduce(0, +) / Double(sizes.count)

        let countScore = min(Double(swings) / Double(reps), 1)
        let rhythmScore = swings < 2 ? 0 : 1 - clamp((beat - ticTacMaxCV) / ticTacMaxCV)
        let passed = swings >= reps && beat <= ticTacMaxCV
        return DrillResult(
            score: 0.7 * countScore + 0.3 * rhythmScore, passed: passed,
            metrics: [Metric(Name.swings, Double(swings), unit: "×", target: Double(reps)),
                      Metric(Name.swingSize, average, unit: "°"),
                      Metric(Name.rhythm, beat * 100, unit: "%", target: ticTacMaxCV * 100)],
            tip: countScore < 1 ? .widerSwings : .steadyRhythm)
    }

    /// Smallest nose swing that counts for tic-tac.
    static let ticTacSwingDeg = 20.0
    /// Most variation allowed in the time between swings.
    static let ticTacMaxCV = 0.3

    // MARK: - Helpers
    /// Largest rise and largest drop between any earlier and later value.
    static func biggestSwings(_ values: [Double]) -> (rise: Double, drop: Double) {
        var low = Double.infinity, high = -Double.infinity, rise = 0.0, drop = 0.0
        for v in values {
            low = min(low, v)
            high = max(high, v)
            rise = max(rise, v - low)
            drop = max(drop, high - v)
        }
        return (rise, drop)
    }

    /// Heading extremes where the direction then reverses by at least `minSwing` degrees (a zigzag filter).
    /// Only confirmed extremes count, so the first one is where the board started moving.
    static func turningPoints(_ samples: [BoardSample], minSwing: Double) -> [BoardSample] {
        guard var low = samples.first else { return [] }
        var high = low, candidate = low
        var direction = 0  // +1 heading rising, -1 falling, 0 not decided yet
        var points: [BoardSample] = []
        for s in samples.dropFirst() {
            switch direction {
            case 0:
                // <= and >=: while the board is still, keep the latest sample, so the first swing starts when it moves.
                if s.heading <= low.heading { low = s }
                if s.heading >= high.heading { high = s }
                if high.heading - low.heading >= minSwing {
                    let rising = high.t > low.t
                    points.append(rising ? low : high)
                    candidate = rising ? high : low
                    direction = rising ? 1 : -1
                }
            case 1:
                if s.heading > candidate.heading { candidate = s }
                else if candidate.heading - s.heading >= minSwing { points.append(candidate); candidate = s; direction = -1 }
            default:
                if s.heading < candidate.heading { candidate = s }
                else if s.heading - candidate.heading >= minSwing { points.append(candidate); candidate = s; direction = 1 }
            }
        }
        // The last candidate is never confirmed by a reversal: the ride just ended, so its time means nothing.
        return points
    }

    /// Splits `items` into three consecutive groups of (nearly) equal size; the earlier groups get any extra.
    static func thirds<T>(_ items: [T]) -> [[T]] {
        let base = items.count / 3, extra = items.count % 3
        var groups: [[T]] = []
        var start = 0
        for i in 0..<3 {
            let size = base + (i < extra ? 1 : 0)
            groups.append(Array(items[start..<start + size]))
            start += size
        }
        return groups
    }


    /// The longest run of turns on alternating edges, each joined by an edge change.
    /// A time in `breaks` (a push or foot down) between two turns starts a new run.
    static func longestLinkedChain(_ ride: RideAnalysis, breaks: [Double] = []) -> [EdgeSegment] {
        let minHeading = ride.profile.sTurnMinHeadingDeg
        var best: [EdgeSegment] = []
        var current: [EdgeSegment] = []
        var flatGap = 0.0
        for segment in ride.segments {
            if segment.edge == .flat { flatGap += segment.duration; continue }
            let isTurn = abs(segment.headingChange) >= minHeading
            if isTurn, let last = current.last, last.edge != segment.edge, flatGap <= RideAnalysis.maxFlatGapSec,
               !breaks.contains(where: { $0 > last.start && $0 <= segment.start }) {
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
        static let wideTurn = LocalizedText(en: "Wide turns (average)", zhTW: "大彎（平均）")
        static let mediumTurn = LocalizedText(en: "Medium turns (average)", zhTW: "中彎（平均）")
        static let tightTurn = LocalizedText(en: "Tight turns (average)", zhTW: "小彎（平均）")
        static let biggerLoop = LocalizedText(en: "Bigger loop", zhTW: "較大的一圈")
        static let smallerLoop = LocalizedText(en: "Smaller loop", zhTW: "較小的一圈")
        static let swings = LocalizedText(en: "Nose swings", zhTW: "板頭擺動次數")
        static let swingSize = LocalizedText(en: "Average swing", zhTW: "平均擺動角度")
        static let footDowns = LocalizedText(en: "Pushes / foot down", zhTW: "推地／踩地次數")
        static let balance = LocalizedText(en: "Off centre, heel ↔ toe", zhTW: "前後刃偏離中間")
        static let wobble = LocalizedText(en: "Wobble", zhTW: "晃動")
    }
}
