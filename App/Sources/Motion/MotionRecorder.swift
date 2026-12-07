import CoreMotion
import Observation
import SBCoachKit

/// Records CoreMotion `deviceMotion` at 100 Hz as `RawSample`s.
@Observable
final class MotionRecorder {
    static let rateHz = 100.0

    private(set) var isRunning = false
    /// Everything recorded since `start()`. Not observed: it changes 100 times a second.
    @ObservationIgnored private(set) var samples: [RawSample] = []
    /// Called on the main queue for every sample.
    @ObservationIgnored var onSample: ((RawSample) -> Void)?

    @ObservationIgnored private let manager = CMMotionManager()
    @ObservationIgnored private var startTimestamp: TimeInterval?

    var isAvailable: Bool { manager.isDeviceMotionAvailable }

    func start() {
        guard isAvailable, !isRunning else { return }
        samples = []
        startTimestamp = nil
        isRunning = true
        manager.deviceMotionUpdateInterval = 1 / Self.rateHz
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            let t0 = startTimestamp ?? motion.timestamp
            startTimestamp = t0
            let sample = RawSample(
                t: motion.timestamp - t0,
                gravity: Vector3(motion.gravity.x, motion.gravity.y, motion.gravity.z),
                rotationRate: Vector3(motion.rotationRate.x, motion.rotationRate.y, motion.rotationRate.z)
            )
            samples.append(sample)
            onSample?(sample)
        }
    }

    @discardableResult
    func stop() -> [RawSample] {
        manager.stopDeviceMotionUpdates()
        isRunning = false
        return samples
    }
}
