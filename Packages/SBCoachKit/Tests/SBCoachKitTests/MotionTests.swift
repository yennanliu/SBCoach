import Foundation
import Testing
@testable import SBCoachKit

@Suite struct CalibrationTests {
    let ride = SyntheticRide()

    @Test func rollIsPositiveTowardToesAndNegativeTowardHeels() throws {
        let cal = try ride.calibration()
        for angle in [-15.0, -5, 0, 5, 15] {
            let g = ride.level.rotated(around: ride.axis, degrees: angle)
            #expect(abs(cal.roll(gravity: g) - angle) < 0.01)
        }
    }

    @Test func pitchDoesNotChangeRoll() throws {
        let cal = try ride.calibration()
        let pitchAxis = ride.level.cross(ride.axis).normalized
        let nosedUp = ride.level.rotated(around: pitchAxis, degrees: 10)
        #expect(abs(cal.roll(gravity: nosedUp)) < 0.01)
    }

    @Test func worksWithThePhoneFlippedOver() throws {
        let flipped = SyntheticRide(level: Vector3(-0.1, 0.2, 0.97).normalized)
        let cal = try flipped.calibration()
        let g = flipped.level.rotated(around: flipped.axis, degrees: -8)
        #expect(abs(cal.roll(gravity: g) + 8) < 0.01)
    }

    @Test func rejectsMovingDuringStillStep() {
        let wobbly = ride.samples(duration: 3, roll: { t in 6 * sin(t * 4) })
        let lean = ride.samples(duration: 2, roll: { _ in 10 })
        #expect(throws: Calibration.Failure.notStill) { try Calibration(still: wobbly, toeLean: lean) }
    }

    @Test func rejectsTinyLean() {
        let still = ride.samples(duration: 3, roll: { _ in 0 })
        let lean = ride.samples(duration: 2, roll: { _ in 1.5 })
        #expect(throws: Calibration.Failure.leanTooSmall) { try Calibration(still: still, toeLean: lean) }
    }

    @Test func yawRateIsMeasuredAroundVertical() throws {
        let cal = try ride.calibration()
        let sample = ride.samples(duration: 0.01, roll: { _ in 12 }, yawRate: { _ in 30 })[0]
        #expect(abs(cal.yawRate(sample) - 30) < 0.01)
    }
}

@Suite struct ProcessingTests {
    @Test func lowPassSmoothsAStep() {
        var filter = LowPassFilter(cutoffHz: 5)
        _ = filter(0, dt: 0.01)
        let first = filter(10, dt: 0.01)
        #expect(first > 0 && first < 10)
        var last = first
        for _ in 0..<100 { last = filter(10, dt: 0.01) }
        #expect(abs(last - 10) < 0.01)
    }

    @Test func headingIntegratesYawRate() throws {
        let ride = SyntheticRide()
        let samples = ride.samples(duration: 3, roll: { _ in 0 }, yawRate: { _ in 30 })
        let board = MotionProcessor.process(samples, calibration: try ride.calibration())
        // 30 °/s for ~3 s ≈ 90° (minus the filter's short warm-up).
        #expect(abs(board.last!.heading - 90) < 5)
    }

    @Test func noisyRollIsFilteredNearTruth() throws {
        var ride = SyntheticRide()
        ride.noiseDeg = 3
        let samples = ride.samples(duration: 2, roll: { _ in 8 })
        let board = MotionProcessor.process(samples, calibration: try SyntheticRide().calibration())
        let tail = board.suffix(100).map(\.roll)
        #expect(abs(tail.reduce(0, +) / Double(tail.count) - 8) < 0.5)
        #expect(tail.allSatisfy { abs($0 - 8) < 2 })
    }
}

@Test func csvRoundTrips() throws {
    let samples = SyntheticRide().samples(duration: 0.05, roll: { _ in 5 }, yawRate: { _ in 10 })
    let decoded = try SampleCSV.decode(SampleCSV.encode(samples))
    #expect(decoded.count == samples.count)
    for (a, b) in zip(decoded, samples) {
        #expect(abs(a.t - b.t) < 1e-4 && (a.gravity - b.gravity).length < 1e-4 && (a.rotationRate - b.rotationRate).length < 1e-4)
    }
    #expect(throws: SampleCSV.DecodingError(line: 2)) { try SampleCSV.decode("t,gx,gy,gz,rx,ry,rz\n1,2,3\n") }
}

@Test func csvCarriesCalibration() throws {
    let ride = SyntheticRide()
    let calibration = try ride.calibration()
    let csv = SampleCSV.encode(ride.samples(duration: 0.1, roll: { _ in 5 }), calibration: calibration)
    let recording = try SampleCSV.decodeRecording(csv)
    let decoded = try #require(recording.calibration)
    #expect((decoded.level - calibration.level).length < 1e-5)
    #expect((decoded.rollAxis - calibration.rollAxis).length < 1e-5)
    #expect(recording.samples.count == 10)
}
