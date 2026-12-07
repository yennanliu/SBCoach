import Foundation

/// A board-frame reading: what the analysis works with.
public struct BoardSample: Codable, Equatable, Sendable {
    /// Seconds since the recording started.
    public var t: Double
    /// Edge angle in degrees (+ toe-side, − heel-side), low-pass filtered.
    public var roll: Double
    /// Turning speed in degrees per second, low-pass filtered.
    public var yawRate: Double
    /// Direction in degrees, integrated from `yawRate` (relative to the start).
    public var heading: Double

    public init(t: Double, roll: Double, yawRate: Double, heading: Double) {
        self.t = t
        self.roll = roll
        self.yawRate = yawRate
        self.heading = heading
    }
}

/// One-pole low-pass filter. Smooths sensor noise and foot vibration from the wheels.
public struct LowPassFilter: Sendable {
    public let cutoffHz: Double
    private var value: Double?

    public init(cutoffHz: Double) {
        self.cutoffHz = cutoffHz
    }

    public mutating func callAsFunction(_ input: Double, dt: Double) -> Double {
        guard let previous = value, dt > 0 else { value = input; return input }
        let rc = 1 / (2 * .pi * cutoffHz)
        let next = previous + (dt / (rc + dt)) * (input - previous)
        value = next
        return next
    }
}

/// Turns raw phone readings into board readings: calibrate → filter → integrate heading.
/// Works one sample at a time, so the same code runs live and on recorded files.
public struct MotionProcessor: Sendable {
    public static let cutoffHz = 5.0

    public let calibration: Calibration
    private var rollFilter = LowPassFilter(cutoffHz: cutoffHz)
    private var yawFilter = LowPassFilter(cutoffHz: cutoffHz)
    private var lastT: Double?
    private var heading = 0.0

    public init(calibration: Calibration) {
        self.calibration = calibration
    }

    public mutating func process(_ sample: RawSample) -> BoardSample {
        let dt = lastT.map { min(max(sample.t - $0, 0), 0.1) } ?? 0
        lastT = sample.t
        let roll = rollFilter(calibration.roll(gravity: sample.gravity), dt: dt)
        let yawRate = yawFilter(calibration.yawRate(sample), dt: dt)
        heading += yawRate * dt
        return BoardSample(t: sample.t, roll: roll, yawRate: yawRate, heading: heading)
    }

    /// Processes a whole recording.
    public static func process(_ samples: [RawSample], calibration: Calibration) -> [BoardSample] {
        var processor = MotionProcessor(calibration: calibration)
        return samples.map { processor.process($0) }
    }
}
