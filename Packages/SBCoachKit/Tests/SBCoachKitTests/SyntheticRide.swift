import Foundation
@testable import SBCoachKit

/// Generates raw phone readings for a made-up ride: the phone is placed in an arbitrary
/// orientation, and the board rolls by `roll(t)` degrees while turning at `yawRate(t)` °/s.
struct SyntheticRide {
    /// Gravity direction in the phone frame when the board is level. Deliberately not axis-aligned.
    var level = Vector3(0.2, -0.3, -0.93).normalized
    /// A direction perpendicular to `level`: the board's long axis in the phone frame.
    var axis: Vector3 { level.cross(Vector3(1, 0, 0)).normalized }
    var rate = 100.0
    var noiseDeg = 0.0

    /// `along`: acceleration along the board in g (pushes), `across`: sideways (the pull of a turn).
    /// With neither, the samples carry no acceleration, like recordings made before it was saved.
    func samples(duration: Double, roll: (Double) -> Double, yawRate: (Double) -> Double = { _ in 0 },
                 along: ((Double) -> Double)? = nil, across: ((Double) -> Double)? = nil) -> [RawSample] {
        var generator = SeededGenerator(seed: 7)
        return (0..<Int(duration * rate)).map { i in
            let t = Double(i) / rate
            let noise = noiseDeg == 0 ? 0 : Double.random(in: -noiseDeg...noiseDeg, using: &generator)
            let g = level.rotated(around: axis, degrees: roll(t) + noise)
            let up = g.normalized * -1
            var acceleration: Vector3?
            if along != nil || across != nil {
                let side = axis.cross(up).normalized
                acceleration = axis * (along?(t) ?? 0) + side * (across?(t) ?? 0)
            }
            return RawSample(t: t, gravity: g, rotationRate: up * (yawRate(t) * .pi / 180), userAcceleration: acceleration)
        }
    }

    /// The calibration a rider would produce: stand still, then lean 10° onto the toes.
    func calibration() throws -> Calibration {
        try Calibration(still: samples(duration: 3, roll: { _ in 0 }),
                        toeLean: samples(duration: 2, roll: { _ in 10 }))
    }
}

struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }
}
