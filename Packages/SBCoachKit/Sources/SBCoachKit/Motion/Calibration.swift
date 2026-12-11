import Foundation

/// Maps the phone's frame to the board: which way is "level", and which axis the board rolls around.
///
/// Two short steps make the phone placement irrelevant (face up or down, any direction, board or pocket):
/// 1. Stand still for ~3 s: the mean gravity direction is "level".
/// 2. Lean onto the toes and hold: the rotation from level to that lean gives the roll axis,
///    and fixes the sign so that **toe-side is positive** whatever the stance.
public struct Calibration: Codable, Equatable, Sendable {
    /// Gravity direction when level (unit vector, phone frame).
    public let level: Vector3
    /// Roll axis (unit vector, phone frame). Rotating `level` around it by +θ = leaning θ toward the toes.
    public let rollAxis: Vector3

    public enum Failure: Error, Equatable {
        /// Not enough samples to work with.
        case notEnoughData
        /// The rider moved during the "stand still" step.
        case notStill
        /// The toe lean was too small to find the roll axis.
        case leanTooSmall
    }

    /// Largest wobble allowed for most (90 %) of the "stand still" step. A rider on a loose surfskate,
    /// or with the phone in a pocket, sways a little: requiring every sample within it failed real riders.
    public static let maxStillDeviationDeg = 3.0
    /// Largest wobble allowed at any moment of the "stand still" step.
    public static let maxStillPeakDeg = 8.0
    /// Smallest toe lean that gives a reliable axis.
    public static let minLeanDeg = 4.0

    public init(level: Vector3, rollAxis: Vector3) {
        self.level = level.normalized
        self.rollAxis = rollAxis.normalized
    }

    /// Builds a calibration from the "stand still" and "lean on your toes" recordings.
    public init(still: [RawSample], toeLean: [RawSample]) throws {
        guard still.count >= 10, toeLean.count >= 10 else { throw Failure.notEnoughData }

        let level = Vector3.mean(still.map(\.gravity)).normalized
        let wobble = still.map { $0.gravity.angle(to: level) }
        let steady = wobble.filter { $0 <= Self.maxStillDeviationDeg }.count
        guard steady * 10 >= wobble.count * 9, wobble.max()! <= Self.maxStillPeakDeg else {
            throw Failure.notStill
        }

        // Use the deepest part of the lean (top 30 % by angle), so a slow start doesn't matter.
        let leaning = toeLean.map(\.gravity).sorted { $0.angle(to: level) > $1.angle(to: level) }
        let toe = Vector3.mean(Array(leaning.prefix(max(1, leaning.count * 3 / 10)))).normalized
        guard toe.angle(to: level) >= Self.minLeanDeg else { throw Failure.leanTooSmall }

        self.init(level: level, rollAxis: level.cross(toe))
    }

    /// Edge angle in degrees: + toe-side, − heel-side, 0 level. Nose/tail pitch is ignored.
    public func roll(gravity: Vector3) -> Double {
        let inPlane = gravity - rollAxis * rollAxis.dot(gravity)
        return atan2(rollAxis.dot(level.cross(inPlane)), level.dot(inPlane)) * 180 / .pi
    }

    /// Turning speed around the vertical axis, in degrees per second.
    public func yawRate(_ sample: RawSample) -> Double {
        let up = (sample.gravity.length > 0 ? sample.gravity : level).normalized * -1
        return sample.rotationRate.dot(up) * 180 / .pi
    }
}
