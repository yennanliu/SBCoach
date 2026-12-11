import Combine
import CoreMotion
import SBCoachKit

/// Records CoreMotion `deviceMotion` at 100 Hz as `RawSample`s.
/// In the Simulator (no motion sensors) it plays a `SimulatedMotion` script instead.
final class MotionRecorder: ObservableObject {
    static let rateHz = 100.0

    @Published private(set) var isRunning = false
    /// Everything recorded since `start()`. Not observed: it changes 100 times a second.
    private(set) var samples: [RawSample] = []
    /// Called on the main queue for every sample.
    var onSample: ((RawSample) -> Void)?

    /// One for the whole app, as Apple asks: several managers can lower the rate each one gets. Calibration and
    /// the ride each have a recorder, and SwiftUI may build a new screen before the old one has stopped.
    private static let sharedManager = CMMotionManager()
    private var manager: CMMotionManager { Self.sharedManager }
    /// The recorder that started the updates: one stopped late cannot stop the one running now.
    private static var activeRecorder: ObjectIdentifier?
    private var startTimestamp: TimeInterval?
    private let simulation: SimulatedMotion
    private var simulationTimer: Timer?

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
        Self.activeRecorder = ObjectIdentifier(self)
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
        if Self.activeRecorder == ObjectIdentifier(self) {
            manager.stopDeviceMotionUpdates()
            Self.activeRecorder = nil
        }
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
