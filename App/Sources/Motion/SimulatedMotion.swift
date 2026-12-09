import Foundation
import SBCoachKit

/// Scripted sensor data for the iOS Simulator, which has no motion sensors.
/// Lets the calibration, sensor check and practice screens run (and be UI-tested) without a device.
enum SimulatedMotion {
    /// Stand still, then lean 10° onto the toes from 4 s, i.e. after the 3.5 s "stand still" step,
    /// like a rider reacting to the spoken prompt.
    case calibration
    /// Level for 2 s, then smooth S-turns: ±13° edges, 2 s per turn, turning while on an edge.
    case ride

    static var isActive: Bool {
        #if targetEnvironment(simulator)
        true
        #else
        false
        #endif
    }

    func sample(at t: Double) -> RawSample {
        let roll: Double, yawRate: Double
        switch self {
        case .calibration:
            roll = t < 4 ? 0 : 10
            yawRate = 0
        case .ride:
            let s = t < 2 ? 0 : sin((t - 2) * .pi / 2)
            roll = 13 * s
            yawRate = -40 * s
        }
        let level = Vector3(0, 0, -1)
        let gravity = level.rotated(around: Vector3(0, 1, 0), degrees: roll + 0.3 * sin(t * 37))
        // No pushes: the board rolls on by itself, so the push detector (B11) runs and finds none.
        return RawSample(t: t, gravity: gravity, rotationRate: gravity.normalized * -(yawRate * .pi / 180), userAcceleration: .zero)
    }
}
