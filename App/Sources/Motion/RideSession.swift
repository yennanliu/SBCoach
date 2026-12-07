import Observation
import SBCoachKit

/// A calibrated recording: raw samples in, board samples (edge angle, turning) and edges out, live.
@Observable
final class RideSession {
    let recorder = MotionRecorder()
    /// Latest board reading, updated ~20 times a second for the UI.
    private(set) var latest: BoardSample?
    /// Current edge, using the same thresholds as the scoring.
    private(set) var edge: BoardEdge = .flat

    @ObservationIgnored private(set) var boardSamples: [BoardSample] = []
    @ObservationIgnored private(set) var profile: BoardProfile?
    /// Called when the rider gets onto an edge (not when returning to flat).
    @ObservationIgnored var onEdge: ((BoardEdge) -> Void)?
    @ObservationIgnored private var processor: MotionProcessor?
    @ObservationIgnored private var edges: EdgeStateMachine?

    var isRunning: Bool { recorder.isRunning }

    func start(calibration: Calibration, profile: BoardProfile) {
        self.profile = profile
        processor = MotionProcessor(calibration: calibration)
        edges = EdgeStateMachine(profile: profile)
        boardSamples = []
        latest = nil
        edge = .flat
        recorder.onSample = { [weak self] raw in self?.handle(raw) }
        recorder.start()
    }

    @discardableResult
    func stop() -> (raw: [RawSample], board: [BoardSample]) {
        let raw = recorder.stop()
        recorder.onSample = nil
        return (raw, boardSamples)
    }

    private func handle(_ raw: RawSample) {
        guard var processor, var edges else { return }
        let sample = processor.process(raw)
        let change = edges.update(roll: sample.roll, t: sample.t)
        self.processor = processor
        self.edges = edges
        boardSamples.append(sample)
        if let change {
            edge = change.edge
            if change.edge != .flat { onEdge?(change.edge) }
        }
        if boardSamples.count % 5 == 0 { latest = sample }
    }
}
