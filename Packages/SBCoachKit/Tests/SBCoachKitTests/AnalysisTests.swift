import Foundation
import Testing
@testable import SBCoachKit

/// One part of a scripted ride: hold `roll` degrees and turn at `yaw` °/s for `duration` seconds.
/// Roll ramps linearly from the previous piece over the first `ramp` seconds.
struct Piece {
    var duration: Double
    var roll: Double
    var yaw: Double = 0
    var ramp: Double = 0.4
}

/// Runs a scripted ride through the full pipeline: synthetic sensors → calibration → processing → analysis.
/// With `along` (acceleration along the board, in g) the samples carry acceleration, and pushes are detected.
func analyze(_ pieces: [Piece], board: BoardType = .surfskate, mount: MountMode = .board, noise: Double = 0.5,
             along: ((Double) -> Double)? = nil) throws -> RideAnalysis {
    var ride = SyntheticRide()
    ride.noiseDeg = noise
    let starts = pieces.indices.map { i in pieces[..<i].map(\.duration).reduce(0, +) }
    func piece(at t: Double) -> Int { starts.lastIndex { $0 <= t } ?? 0 }
    let roll: (Double) -> Double = { t in
        let i = piece(at: t)
        let p = pieces[i], previous = i > 0 ? pieces[i - 1].roll : 0
        let k = p.ramp > 0 ? min((t - starts[i]) / p.ramp, 1) : 1
        return previous + (p.roll - previous) * k
    }
    let samples = ride.samples(duration: pieces.map(\.duration).reduce(0, +), roll: roll,
                               yawRate: { pieces[piece(at: $0)].yaw }, along: along)
    return RideAnalysis(raw: samples, calibration: try SyntheticRide().calibration(),
                        profile: BoardProfiles.bundled.profile(board: board, mount: mount), mount: mount)
}

/// Alternating heel/toe turns: `count` turns of `seconds` each, with `peak` degrees and `yaw` °/s.
func sTurns(count: Int, seconds: [Double], heel: Double = -13, toe: Double = 13, yaw: Double = 40) -> [Piece] {
    [Piece(duration: 1, roll: 0)] + (0..<count).map { i in
        let isHeel = i % 2 == 0
        return Piece(duration: seconds[i % seconds.count], roll: isHeel ? heel : toe, yaw: isHeel ? yaw : -yaw)
    } + [Piece(duration: 1, roll: 0)]
}

@Suite struct ProfileTests {
    @Test func pocketModeScalesAngles() {
        let profiles = BoardProfiles.bundled
        let board = profiles.profile(board: .surfskate, mount: .board)
        let pocket = profiles.profile(board: .surfskate, mount: .pocket)
        #expect(board.edgeEnterDeg == 6)
        #expect(abs(pocket.edgeEnterDeg - 4.8) < 1e-9)
        #expect(pocket.debounceSec == 0.2)
        #expect(profiles.profile(board: .regular, mount: .board).cTurnMinHeadingDeg == 60)
    }
}

@Suite struct EdgeStateMachineTests {
    let profile = BoardProfiles.bundled.profile(board: .surfskate, mount: .board)

    @Test func hysteresisAndDebounce() {
        var machine = EdgeStateMachine(profile: profile)
        var changes: [EdgeStateMachine.Change] = []
        // 0.1 s spike to 8° (shorter than debounce): ignored. Then a real toe edge from t = 1.
        let rolls: [(Double, Double)] = (0..<300).map { i in
            let t = Double(i) / 100
            if t >= 0.3 && t < 0.4 { return (t, 8) }
            if t >= 1 && t < 2 { return (t, 8) }
            if t >= 2 && t < 2.5 { return (t, 4) }   // between exit (3) and enter (6): still toe
            return (t, 0)
        }
        for (t, roll) in rolls {
            if let change = machine.update(roll: roll, t: t) { changes.append(change) }
        }
        #expect(changes.map(\.edge) == [.toe, .flat])
        #expect(abs(changes[0].since - 1) < 0.011)
        #expect(abs(changes[1].since - 2.5) < 0.011)
    }
}

@Suite struct DrillTests {
    func evaluate(_ kind: DrillSpec.Kind, reps: Int? = nil, seconds: Double? = nil, tolerance: Double? = nil,
                  both: Bool? = nil, _ ride: RideAnalysis) -> DrillResult {
        DrillEvaluator.evaluate(DrillSpec(kind: kind, reps: reps, seconds: seconds, toleranceDeg: tolerance, bothEdges: both), ride)
    }

    @Test func steadyPassesWhenLevel() throws {
        let ride = try analyze([Piece(duration: 22, roll: 1)])
        let result = evaluate(.steady, seconds: 20, tolerance: 3, ride)
        #expect(result.passed)
        #expect(result.score == 100)
    }

    @Test func steadyFailsWhenWobbling() throws {
        let ride = try analyze((0..<12).map { Piece(duration: 2, roll: $0 % 2 == 0 ? 6 : -6, ramp: 0.2) })
        let result = evaluate(.steady, seconds: 20, tolerance: 3, ride)
        #expect(!result.passed)
        #expect(result.tip == .keepLevel)
    }

    @Test func edgeHoldBothSides() throws {
        let good = try analyze([Piece(duration: 1, roll: 0), Piece(duration: 1.6, roll: 10), Piece(duration: 1, roll: 0),
                                Piece(duration: 1.6, roll: -10), Piece(duration: 1, roll: 0)])
        #expect(evaluate(.edgeHold, seconds: 1, both: true, good).passed)

        let toeOnly = try analyze([Piece(duration: 1, roll: 0), Piece(duration: 2, roll: 10), Piece(duration: 1, roll: 0),
                                   Piece(duration: 2, roll: -3), Piece(duration: 1, roll: 0)])
        let result = evaluate(.edgeHold, seconds: 1, both: true, toeOnly)
        #expect(!result.passed)
        #expect(result.tip == .moreHeel)
        #expect(result.score == 50)
    }

    @Test func rockingCountsAlternations() throws {
        let pieces = [Piece(duration: 1, roll: 0)] + (0..<12).map { Piece(duration: 1.5, roll: $0 % 2 == 0 ? 10 : -10, ramp: 0.6) }
        let result = try evaluate(.rocking, reps: 10, analyze(pieces))
        #expect(result.passed)
        #expect(result.metrics[0].value == 11)
    }

    @Test func smoothEdgeChangesPass() throws {
        let pieces = [Piece(duration: 1, roll: 0)] + (0..<7).map { Piece(duration: 1.5, roll: $0 % 2 == 0 ? -12 : 12, ramp: 0.5) }
        let ride = try analyze(pieces)
        #expect(ride.edgeChanges.count == 6)
        #expect(ride.edgeChanges.allSatisfy { $0.isSmooth })
        #expect(evaluate(.edgeChange, reps: 6, ride).passed)
    }

    @Test func snappedEdgeChangesAreNotSmooth() throws {
        let pieces = [Piece(duration: 1, roll: 0)] + (0..<7).map { Piece(duration: 1.5, roll: $0 % 2 == 0 ? -12 : 12, ramp: 0.02) }
        let result = try evaluate(.edgeChange, reps: 6, analyze(pieces))
        #expect(!result.passed)
        #expect(result.tip == .smootherEdgeChange)
    }

    @Test func lingeringFlatAsksForQuickerChange() throws {
        let pieces = [Piece(duration: 1, roll: 0)] + (0..<7).flatMap { i in
            [Piece(duration: 1.5, roll: i % 2 == 0 ? -12 : 12, ramp: 0.2), Piece(duration: 1.2, roll: 0, ramp: 0.2)]
        }
        let result = try evaluate(.edgeChange, reps: 6, analyze(pieces))
        #expect(!result.passed)
        #expect(result.tip == .quickerEdgeChange)
    }

    @Test func cTurnNeedsHeadingChange() throws {
        let turn = try analyze([Piece(duration: 1, roll: 0), Piece(duration: 4, roll: 14, yaw: 30), Piece(duration: 1, roll: 0)])
        #expect(evaluate(.cTurn, reps: 1, turn).passed)

        let straight = try analyze([Piece(duration: 1, roll: 0), Piece(duration: 4, roll: 14, yaw: 5), Piece(duration: 1, roll: 0)])
        let result = evaluate(.cTurn, reps: 1, straight)
        #expect(!result.passed)
        #expect(result.tip == .holdEdgeLonger)
    }

    @Test func steadySTurnsPass() throws {
        let result = try evaluate(.sTurn, reps: 4, analyze(sTurns(count: 5, seconds: [2])))
        #expect(result.passed, "\(result.metrics.map(\.formatted))")
        #expect(result.metrics[0].value == 5)
    }

    @Test func unevenRhythmFails() throws {
        let result = try evaluate(.sTurn, reps: 4, analyze(sTurns(count: 6, seconds: [1.5, 4], yaw: 60)))
        #expect(!result.passed)
        #expect(result.tip == .steadyRhythm)
    }

    @Test func weakHeelSideFails() throws {
        let result = try evaluate(.sTurn, reps: 4, analyze(sTurns(count: 5, seconds: [2], heel: -7, toe: 15)))
        #expect(!result.passed)
        #expect(result.tip == .moreHeel)
    }

    @Test func tooFewLinkedTurns() throws {
        let result = try evaluate(.sTurn, reps: 4, analyze(sTurns(count: 2, seconds: [2])))
        #expect(!result.passed)
        #expect(result.tip == .linkTurns)
    }

    /// Wide → medium → tight: three turns each, shorter every set. Faster yaw keeps tight turns above the minimum heading.
    func ladder(wide: Double = 3, medium: Double = 2, tight: Double = 1.4) -> [Piece] {
        let sets = [(wide, 30.0), (medium, 40.0), (tight, 60.0)]
        var pieces = [Piece(duration: 1, roll: 0)]
        for (i, (seconds, yaw)) in sets.flatMap({ Array(repeating: $0, count: 3) }).enumerated() {
            let isHeel = i % 2 == 0
            pieces.append(Piece(duration: seconds, roll: isHeel ? -13 : 13, yaw: isHeel ? yaw : -yaw))
        }
        return pieces + [Piece(duration: 1, roll: 0)]
    }

    @Test func radiusLadderPassesWhenTurnsGetTighter() throws {
        let result = try evaluate(.radiusLadder, reps: 9, analyze(ladder()))
        #expect(result.passed, "\(result.metrics.map(\.formatted))")
        #expect(result.metrics[0].value == 9)
        #expect(result.metrics[1].value > result.metrics[2].value && result.metrics[2].value > result.metrics[3].value)
    }

    @Test func radiusLadderFailsWhenTurnsStayTheSameSize() throws {
        let result = try evaluate(.radiusLadder, reps: 9, analyze(sTurns(count: 9, seconds: [2], yaw: 40)))
        #expect(!result.passed)
        #expect(result.tip == .tighterTurns)
    }

    @Test func radiusLadderNeedsEnoughTurns() throws {
        let result = try evaluate(.radiusLadder, reps: 9, analyze(Array(ladder().prefix(6))))
        #expect(!result.passed)
        #expect(result.tip == .rideLonger)
    }

    /// Alternating turns of the given lengths, each turning 90° (yaw scaled to the duration).
    func turns(_ seconds: [Double], trailingFlat: Bool = true) -> [Piece] {
        [Piece(duration: 1, roll: 0)] + seconds.enumerated().map { i, s in
            Piece(duration: s, roll: i % 2 == 0 ? -13 : 13, yaw: (i % 2 == 0 ? 1 : -1) * 90 / s)
        } + (trailingFlat ? [Piece(duration: 1, roll: 0)] : [])
    }

    @Test func radiusLadderIgnoresTheTurnStillInProgress() throws {
        // Mid-recording: 8 finished turns, and a 9th cut short by the end of the data. It must not count,
        // or its short duration would pass the ladder early.
        let result = try evaluate(.radiusLadder, reps: 9, analyze(turns([3, 3, 3, 2, 2, 2, 2, 2, 1], trailingFlat: false)))
        #expect(!result.passed)
        #expect(result.metrics[0].value == 8)
    }

    @Test func radiusLadderRhythmTipIsAboutEachSet() throws {
        let result = try evaluate(.radiusLadder, reps: 9, analyze(turns([2, 4, 6, 2.8, 2.8, 2.8, 1.8, 1.8, 1.8])))
        #expect(!result.passed)
        #expect(result.tip == .evenWithinSets, "not .steadyRhythm, which asks for every turn to be the same length")
    }

    @Test func radiusLadderGoalDefaultsToNineTurns() {
        #expect(DrillSpec(kind: .radiusLadder).goal.en.hasPrefix("Link 9 turns"))
        #expect(DrillSpec(kind: .radiusLadder, reps: 12).goal.en.hasPrefix("Link 12 turns"))
    }

    @Test func radiusLadderSplitsIntoThirds() {
        #expect(DrillEvaluator.thirds(Array(1...10)) == [[1, 2, 3, 4], [5, 6, 7], [8, 9, 10]])
        #expect(DrillEvaluator.thirds([1]) == [[1], [], []])
    }

    @Test func pivotDetectsQuickTurn() throws {
        let ride = try analyze([Piece(duration: 1, roll: 0), Piece(duration: 0.8, roll: 0, yaw: 90), Piece(duration: 1, roll: 0)])
        #expect(evaluate(.pivot, ride).passed)
    }

    @Test func regularBoardUsesLowerThresholds() throws {
        let profile = BoardProfiles.bundled.profile(board: .regular, mount: .board)
        let samples = MotionProcessor.process(
            SyntheticRide().samples(duration: 4, roll: { $0 > 1 && $0 < 3 ? 5 : 0 }),
            calibration: try SyntheticRide().calibration())
        #expect(RideAnalysis(samples: samples, profile: profile).edgeSegments(.toe).count == 1)
        let surf = BoardProfiles.bundled.profile(board: .surfskate, mount: .board)
        #expect(RideAnalysis(samples: samples, profile: surf).edgeSegments(.toe).isEmpty)
    }

    /// A loop on the toe edge, a straight bit, then a loop the other way on the heel edge. 40 °/s for 9 s = 360°.
    func figure8(secondLoop: Double = 9, heel: Double = -13) -> [Piece] {
        [Piece(duration: 1, roll: 0), Piece(duration: 9, roll: 13, yaw: -40), Piece(duration: 1, roll: 0),
         Piece(duration: secondLoop, roll: heel, yaw: 40), Piece(duration: 1, roll: 0)]
    }

    @Test func figure8PassesWithAFullLoopEachWay() throws {
        let result = try evaluate(.figure8, analyze(figure8()))
        #expect(result.passed, "\(result.metrics.map(\.formatted))")
        #expect(result.metrics[1].value >= 300)
    }

    @Test func figure8NeedsTheSecondLoopToo() throws {
        let result = try evaluate(.figure8, analyze(figure8(secondLoop: 4)))
        #expect(!result.passed)
        #expect(result.metrics[1].value < 200)
        #expect(result.tip == .fullLoops)
    }

    @Test func figure8NeedsEvenEdges() throws {
        let result = try evaluate(.figure8, analyze(figure8(heel: -7.5)))
        #expect(!result.passed)
        #expect(result.tip == .moreHeel)
    }

    /// Nose swings on flat ground: no edge, heading going back and forth by `swing` degrees.
    func ticTac(count: Int = 12, seconds: [Double] = [0.5], swing: Double = 40) -> [Piece] {
        [Piece(duration: 1, roll: 0)] + (0..<count).map { i in
            let s = seconds[i % seconds.count]
            return Piece(duration: s, roll: 0, yaw: (i % 2 == 0 ? 1 : -1) * swing / s)
        } + [Piece(duration: 1, roll: 0)]
    }

    @Test func ticTacCountsEvenSwings() throws {
        let result = try evaluate(.ticTac, reps: 10, analyze(ticTac()))
        #expect(result.passed, "\(result.metrics.map(\.formatted))")
        #expect(result.metrics[0].value >= 10)
        #expect(result.metrics[1].value > 30, "swings are about 40° (a little less after filtering)")
    }

    @Test func ticTacNeedsAnEvenBeat() throws {
        let result = try evaluate(.ticTac, reps: 10, analyze(ticTac(seconds: [0.3, 1.0])))
        #expect(!result.passed)
        #expect(result.tip == .steadyRhythm)
    }

    @Test func ticTacGoalDefaultsToTenSwings() {
        #expect(DrillSpec(kind: .ticTac).goal.en.contains("10 times"))
    }

    @Test func ticTacIgnoresSmallWiggles() throws {
        let result = try evaluate(.ticTac, reps: 10, analyze(ticTac(swing: 10)))
        #expect(!result.passed)
        #expect(result.metrics[0].value == 0)
        #expect(result.tip == .widerSwings)
    }

    @Test func longboardSitsBetweenRegularAndSurfskate() {
        let profiles = BoardProfiles.bundled
        let long = profiles.profile(board: .longboard, mount: .board)
        #expect(profiles.regular.edgeEnterDeg < long.edgeEnterDeg && long.edgeEnterDeg < profiles.surfskate.edgeEnterDeg)
        #expect(profiles.regular.targetPeakDeg < long.targetPeakDeg && long.targetPeakDeg < profiles.surfskate.targetPeakDeg)
        #expect(profiles.profile(board: .longboard, mount: .pocket).edgeEnterDeg < long.edgeEnterDeg)
    }

    @Test func everyTipIsTranslated() {
        for tip in Tip.allCases {
            #expect(!tip.text.en.isEmpty && !tip.text.zhTW.isEmpty)
        }
    }
}

@Test func tooFewSmoothEdgeChangesAsksToKeepGoing() throws {
    // 3 smooth edge changes when 6 are needed: the advice is to keep going, not to change technique.
    let pieces = [Piece(duration: 1, roll: 0)] + (0..<4).map { Piece(duration: 1.5, roll: $0 % 2 == 0 ? -12 : 12, ramp: 0.5) }
    let result = DrillEvaluator.evaluate(DrillSpec(kind: .edgeChange, reps: 6), try analyze(pieces))
    #expect(!result.passed)
    #expect(result.tip == .rideLonger)
}

/// B11 (S-turn, no foot down): 10 linked turns with a short flat moment after the fifth,
/// where the rider may push. Turns start at 1 s and last 2 s; the flat moment is 11–11.9 s.
@Suite struct NoFootDownTests {
    let drill = DrillSpec(kind: .sTurn, reps: 8, noFootDown: true)
    var pieces: [Piece] {
        sTurns(count: 5, seconds: [2]).dropLast() + [Piece(duration: 0.9, roll: 0)]
            + Array(sTurns(count: 6, seconds: [2]).dropFirst(2))  // continue on the toe edge
    }

    /// A 0.4 s push of 0.3 g starting at `start`.
    func push(at start: Double) -> (Double) -> Double {
        { t in t >= start && t < start + 0.4 ? 0.3 * sin((t - start) / 0.4 * .pi) : 0 }
    }

    @Test func tenTurnsWithoutPushingPass() throws {
        let ride = try analyze(pieces, along: { _ in 0 })
        #expect(ride.pushes == [])
        let result = DrillEvaluator.evaluate(drill, ride)
        #expect(result.passed, "\(result.metrics.map(\.formatted))")
        #expect(result.metrics.last?.value == 0, "no pushes counted")
    }

    @Test func aPushInTheMiddleBreaksTheChain() throws {
        let ride = try analyze(pieces, along: push(at: 11.4))
        #expect(ride.pushes?.count == 1)
        let result = DrillEvaluator.evaluate(drill, ride)
        #expect(!result.passed)
        #expect(result.metrics[0].value == 5, "two chains of 5")
        #expect(result.metrics.last?.value == 1)
        #expect(result.tip == .feetOnBoard)
        // Plain B6 doesn't care about pushes.
        #expect(DrillEvaluator.evaluate(DrillSpec(kind: .sTurn, reps: 8), ride).passed)
    }

    @Test func pushingOffBeforeTheFirstTurnIsFine() throws {
        var start = pieces
        start[0].duration = 2  // push off during the flat start, then turn
        let ride = try analyze(start, along: push(at: 0.3))
        #expect(ride.pushes?.count == 1)
        let result = DrillEvaluator.evaluate(drill, ride)
        #expect(result.passed, "\(result.metrics.map(\.formatted))")
        #expect(result.metrics.last?.value == 0, "the push before the first turn doesn't count")
    }

    @Test func withoutAccelerationItFallsBackToLinkedTurns() throws {
        // Older recordings, or the phone in a pocket: pushes can't be known, so only the chain counts.
        for ride in [try analyze(pieces), try analyze(pieces, mount: .pocket, along: push(at: 11.4))] {
            #expect(ride.pushes == nil)
            let result = DrillEvaluator.evaluate(drill, ride)
            #expect(result.passed, "\(result.metrics.map(\.formatted))")
            #expect(!result.metrics.contains { $0.name == DrillEvaluator.Name.footDowns })
        }
    }
}

/// B1 basic stance: 10 s level and steady.
@Suite struct StanceTests {
    let drill = DrillSpec(kind: .stance, seconds: 10)

    @Test func levelAndSteadyPasses() throws {
        let result = DrillEvaluator.evaluate(drill, try analyze([Piece(duration: 14, roll: 0.5)], noise: 0.5))
        #expect(result.passed, "\(result.metrics.map(\.formatted))")
    }

    @Test func weightOnTheToesFails() throws {
        let result = DrillEvaluator.evaluate(drill, try analyze([Piece(duration: 14, roll: 4)]))
        #expect(!result.passed)
        #expect(result.tip == .weightOffToes)
        #expect(abs(result.metrics[0].value - 4) < 0.5)
    }

    @Test func weightOnTheHeelsFails() throws {
        let result = DrillEvaluator.evaluate(drill, try analyze([Piece(duration: 14, roll: -4)]))
        #expect(result.tip == .weightOffHeels)
    }

    @Test func wobblingFails() throws {
        // Rocking ±4° every second: centred on average, but not steady.
        let pieces = (0..<14).map { Piece(duration: 1, roll: $0 % 2 == 0 ? 4 : -4, ramp: 0.5) }
        let result = DrillEvaluator.evaluate(drill, try analyze(pieces))
        #expect(!result.passed)
        #expect(result.tip == .keepLevel)
        #expect(result.metrics[1].value > DrillEvaluator.stanceMaxWobbleDeg)
    }

    @Test func aGoodStretchInTheMiddleCounts() throws {
        // Settling in for 3 s on the toes, then 10.5 s centred.
        let result = DrillEvaluator.evaluate(drill, try analyze([Piece(duration: 3, roll: 5), Piece(duration: 10.5, roll: 0)]))
        #expect(result.passed, "\(result.metrics.map(\.formatted))")
    }

    @Test func tooShortAsksForMore() throws {
        let result = DrillEvaluator.evaluate(drill, try analyze([Piece(duration: 6, roll: 0)]))
        #expect(!result.passed)
        #expect(result.tip == .rideLonger)
    }
}
