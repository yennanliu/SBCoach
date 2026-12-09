import Foundation
import Testing
@testable import SBCoachKit

private let profile = BoardProfiles.bundled.profile(board: .surfskate, mount: .board)

/// A push: a 0.4 s half-sine of `peakG` along the board, starting at each of `starts`.
private func pushes(at starts: [Double], peakG: Double = 0.3) -> (Double) -> Double {
    { t in
        for start in starts where t >= start && t < start + 0.4 {
            return peakG * sin((t - start) / 0.4 * .pi)
        }
        return 0
    }
}

private func detect(roll: @escaping (Double) -> Double = { _ in 0 }, yawRate: @escaping (Double) -> Double = { _ in 0 },
                    along: ((Double) -> Double)? = { _ in 0 }, across: ((Double) -> Double)? = nil,
                    duration: Double = 8) throws -> [PushEvent]? {
    let ride = SyntheticRide()
    let samples = ride.samples(duration: duration, roll: roll, yawRate: yawRate, along: along, across: across)
    return PushDetector.events(samples, calibration: try ride.calibration(), profile: profile)
}

@Suite struct PushDetectorTests {
    @Test func oldRecordingsWithoutAccelerationGiveNoAnswer() throws {
        #expect(try detect(along: nil) == nil)
    }

    @Test func findsEachPushOnFlatGround() throws {
        let events = try #require(try detect(along: pushes(at: [1, 2.5, 4, 5.5])))
        #expect(events.count == 4)
        for (event, start) in zip(events, [1.0, 2.5, 4, 5.5]) {
            #expect(abs(event.start - start) < 0.3)
            #expect(event.peakG > PushDetector.thresholdG)
        }
    }

    @Test func brakingCountsToo() throws {
        // A foot dragged to slow down pulls the other way.
        let events = try #require(try detect(along: { t in -pushes(at: [3])(t) }))
        #expect(events.count == 1)
    }

    @Test func linkedTurnsWithoutPushesFindNothing() throws {
        // S-turns: on an edge most of the time, a strong sideways pull from each turn, and a little
        // fore/aft surge from pumping while on edge.
        let s = { (t: Double) in sin(t * .pi / 2) }
        let events = try #require(try detect(roll: { 13 * s($0) }, yawRate: { -40 * s($0) },
                                             along: { 0.25 * abs(s($0)) * (abs(s($0)) > 0.8 ? 1 : 0) },
                                             across: { 0.4 * s($0) }))
        #expect(events.isEmpty)
    }

    @Test func wheelVibrationIsFilteredOut() throws {
        let events = try #require(try detect(along: { t in 0.25 * sin(t * 2 * .pi * 25) }))
        #expect(events.isEmpty)
    }

    @Test func vibrationAtTheVeryStartIsNotAPush() throws {
        // The first sample is already at the vibration's peak: the filter must not pass it through.
        let events = try #require(try detect(along: { t in 0.25 * cos(t * 2 * .pi * 25) }))
        #expect(events.isEmpty)
    }

    @Test func pushesInQuickSuccessionMerge() throws {
        // Foot touches down, then pushes off: two bursts 0.15 s apart are one event.
        let events = try #require(try detect(along: pushes(at: [2, 2.55])))
        #expect(events.count == 1)
    }

    @Test func smallBumpsDontCount() throws {
        let events = try #require(try detect(along: pushes(at: [2, 4], peakG: 0.1)))
        #expect(events.isEmpty)
    }
}

@Test func csvKeepsAccelerationAndReadsOldFiles() throws {
    let samples = SyntheticRide().samples(duration: 0.05, roll: { _ in 5 }, along: { _ in 0.2 })
    let csv = SampleCSV.encode(samples)
    #expect(csv.hasPrefix(SampleCSV.headerWithAcceleration))
    let decoded = try SampleCSV.decode(csv)
    for (a, b) in zip(decoded, samples) {
        let x = try #require(a.userAcceleration), y = try #require(b.userAcceleration)
        #expect((x - y).length < 1e-4)
    }
    // 7-column files from older versions still load, without acceleration.
    let old = try SampleCSV.decode("t,gx,gy,gz,rx,ry,rz\n0,0,0,-1,0,0,0\n")
    #expect(old.count == 1 && old[0].userAcceleration == nil)
}

@Test func aCrackUnderTheWheelsIsNotAPush() throws {
    // A 0.06 s jolt, strong enough to cross the threshold after filtering, but far too short for a push.
    let ride = SyntheticRide()
    let samples = ride.samples(duration: 6, roll: { _ in 0 }, along: { t in t >= 3 && t < 3.06 ? -0.8 : 0 })
    let events = try #require(PushDetector.events(samples, calibration: try ride.calibration(),
                                                  profile: BoardProfiles.bundled.profile(board: .surfskate, mount: .board)))
    #expect(events.isEmpty)
}
