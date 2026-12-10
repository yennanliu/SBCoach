import Foundation
import SBCoachKit
import Testing
@testable import SBCoach

/// Integration: the live recording path the practice screen uses (recorder → processor → edge machine),
/// fed by the Simulator's scripted motion in real time.
@MainActor
@Suite struct RideSessionTests {
    @Test func recordsAndFindsEdgesLive() async throws {
        let session = RideSession()
        var edges: [BoardEdge] = []
        session.onEdge = { edges.append($0) }
        let profile = BoardProfiles.bundled.profile(board: .surfskate, mount: .board)
        session.start(calibration: try SimulatedMotionTests.calibrate(), profile: profile)
        #expect(session.isRunning)

        try await Task.sleep(for: .seconds(5))  // 2 s level, then about a turn and a half
        let (raw, board) = session.stop()

        #expect(!session.isRunning)
        #expect(raw.count > 200, "the scripted recorder plays at 100 Hz (got \(raw.count) samples)")
        #expect(board.count == raw.count, "every raw sample is processed")
        #expect(session.latest != nil)
        #expect(edges.contains(.toe), "the first scripted turn is toe-side: \(edges)")
        #expect(!edges.contains(.flat), "onEdge only reports getting onto an edge")

        // Stopped means stopped: no more samples arrive.
        try await Task.sleep(for: .milliseconds(300))
        #expect(session.recorder.samples.count == raw.count)
    }

    @Test func recorderStartsFresh() async throws {
        let recorder = MotionRecorder(simulation: .calibration)
        #expect(recorder.isAvailable, "the Simulator plays a script instead of real sensors")
        recorder.start()
        try await Task.sleep(for: .milliseconds(300))
        let first = recorder.stop()
        #expect(!first.isEmpty)

        recorder.start()
        #expect(recorder.samples.isEmpty, "a new recording does not keep the old samples")
        try await Task.sleep(for: .milliseconds(300))
        let second = recorder.stop()
        #expect(try #require(second.first).t == 0, "time restarts at zero")
    }

    /// The script plays at exactly 100 Hz however late the timer fires, so a stalled main thread
    /// (slow CI runner) delays samples but leaves no gaps in the ride.
    @Test func simulatedSamplesHaveNoGapsWhenTheMainThreadStalls() async throws {
        let recorder = MotionRecorder(simulation: .ride)
        recorder.start()
        try await Task.sleep(for: .milliseconds(200))
        Thread.sleep(forTimeInterval: 0.5)  // block the main thread: no timer ticks
        try await Task.sleep(for: .milliseconds(200))
        let samples = recorder.stop()
        #expect(samples.count >= 80, "\(samples.count) samples")
        let steps = zip(samples.dropFirst(), samples).map { $0.t - $1.t }
        #expect(steps.allSatisfy { abs($0 - 1 / MotionRecorder.rateHz) < 1e-9 }, "largest step \(steps.max() ?? 0) s")
    }
}
