import CoreMotion
import Observation
import SBCoachKit

/// Records CoreMotion `deviceMotion` at 100 Hz as `RawSample`s.
/// In the Simulator (no motion sensors) it plays a `SimulatedMotion` script instead.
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
    @ObservationIgnored private let simulation: SimulatedMotion
    @ObservationIgnored private var simulationTimer: Timer?

    init(simulation: SimulatedMotion = .ride) {
        self.simulation = simulation
    }

    var isAvailable: Bool { manager.isDeviceMotionAvailable || SimulatedMotion.isActive }

    func start() {
        guard isAvailable, !isRunning else { return }
        samples = []
        startTimestamp = nil
        isRunning = true
        if !manager.isDeviceMotionAvailable {
            startSimulation()
            return
        }
        manager.deviceMotionUpdateInterval = 1 / Self.rateHz
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            let t0 = startTimestamp ?? motion.timestamp
            startTimestamp = t0
            record(RawSample(
                t: motion.timestamp - t0,
                gravity: Vector3(motion.gravity.x, motion.gravity.y, motion.gravity.z),
                rotationRate: Vector3(motion.rotationRate.x, motion.rotationRate.y, motion.rotationRate.z),
                userAcceleration: Vector3(motion.userAcceleration.x, motion.userAcceleration.y, motion.userAcceleration.z)
            ))
        }
    }

    @discardableResult
    func stop() -> [RawSample] {
        manager.stopDeviceMotionUpdates()
        simulationTimer?.invalidate()
        simulationTimer = nil
        isRunning = false
        return samples
    }

    private func record(_ sample: RawSample) {
        samples.append(sample)
        onSample?(sample)
    }

    /// Plays the script at exactly 100 Hz, from t = 0. Each timer tick records every sample due by now:
    /// when the main thread stalls (a slow CI runner), samples arrive late but none are lost, as with
    /// CoreMotion, which queues its updates. One sample per tick at the tick's time would leave gaps
    /// that cut short the turns (heading integration caps each step at 0.1 s).
    private func startSimulation() {
        let start = Date()
        var next = 0
        let timer = Timer(timeInterval: 1 / Self.rateHz, repeats: true) { [weak self] _ in
            guard let self else { return }
            let elapsed = Date().timeIntervalSince(start)
            while Double(next) / Self.rateHz <= elapsed {
                record(simulation.sample(at: Double(next) / Self.rateHz))
                next += 1
            }
        }
        // Common mode: keep firing while a list is scrolling.
        RunLoop.main.add(timer, forMode: .common)
        simulationTimer = timer
    }
}
