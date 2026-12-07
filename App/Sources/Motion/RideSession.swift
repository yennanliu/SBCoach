import Observation
import SBCoachKit

/// A calibrated recording: raw samples in, board samples (edge angle, turning) out, live.
@Observable
final class RideSession {
    let recorder = MotionRecorder()
    /// Latest board reading, updated ~20 times a second for the UI.
    private(set) var latest: BoardSample?

    @ObservationIgnored private(set) var boardSamples: [BoardSample] = []
    /// Called for every processed sample (100 Hz), e.g. to drive voice cues.
    @ObservationIgnored var onBoardSample: ((BoardSample) -> Void)?
    @ObservationIgnored private var processor: MotionProcessor?

    var isRunning: Bool { recorder.isRunning }

    func start(calibration: Calibration) {
        processor = MotionProcessor(calibration: calibration)
        boardSamples = []
        latest = nil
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
        guard var processor else { return }
        let sample = processor.process(raw)
        self.processor = processor
        boardSamples.append(sample)
        onBoardSample?(sample)
        if boardSamples.count % 5 == 0 { latest = sample }
    }
}
