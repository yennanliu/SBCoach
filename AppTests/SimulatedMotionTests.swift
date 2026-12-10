import SBCoachKit
import Testing
@testable import SBCoach

/// The UI tests rely on the Simulator's scripted motion: these check, in milliseconds, that the scripts
/// still calibrate and still pass or fail each drill the way the UI tests expect.
@Suite struct SimulatedMotionTests {
    /// Samples the way `MotionRecorder` plays them: 100 Hz from t = 0.
    static func play(_ script: SimulatedMotion, seconds: Double) -> [RawSample] {
        (0..<Int(seconds * MotionRecorder.rateHz)).map { script.sample(at: Double($0) / MotionRecorder.rateHz) }
    }

    /// Calibrates like `CalibrationView`: 3.5 s still, then 3 s lean, skipping the first half second of each.
    static func calibrate() throws -> Calibration {
        let all = play(.calibration, seconds: 6.5)
        let stillCount = 350, settle = 50
        return try Calibration(still: Array(all.prefix(stillCount).dropFirst(settle)),
                               toeLean: Array(all.dropFirst(stillCount + settle)))
    }

    /// Scores the scripted ride like `PracticeView`, on a surfskate with the phone under the board.
    static func score(_ lessonId: String, seconds: Double? = nil) throws -> DrillResult {
        let drill = try #require(LessonCatalog.bundled.lesson(id: lessonId)?.drill)
        let calibration = try calibrate()
        let profile = BoardProfiles.bundled.profile(board: .surfskate, mount: .board)
        let raw = play(.ride, seconds: seconds ?? drill.recordingSeconds)
        var processor = MotionProcessor(calibration: calibration)
        let samples = raw.map { processor.process($0) }
        let pushes = drill.noFootDown == true ? PushDetector.events(raw, calibration: calibration, profile: profile) : nil
        return DrillEvaluator.evaluate(drill, RideAnalysis(samples: samples, profile: profile, pushes: pushes))
    }

    @Test func calibrationScriptCalibratesTowardTheToes() throws {
        let calibration = try Self.calibrate()
        let lean = SimulatedMotion.calibration.sample(at: 5)
        #expect(abs(calibration.roll(gravity: lean.gravity) - 10) < 1, "the scripted lean reads as 10° toe-side")
        #expect(abs(calibration.roll(gravity: SimulatedMotion.calibration.sample(at: 1).gravity)) < 1)
    }

    @Test func rideScriptAlternatesEdgesAndTurns() throws {
        let calibration = try Self.calibrate()
        let toe = SimulatedMotion.ride.sample(at: 3), heel = SimulatedMotion.ride.sample(at: 5)
        #expect(calibration.roll(gravity: toe.gravity) > 10)
        #expect(calibration.roll(gravity: heel.gravity) < -10)
        #expect(abs(calibration.yawRate(toe)) > 30)
        #expect(SimulatedMotion.ride.sample(at: 1).userAcceleration == .zero, "the script never pushes")
    }

    // What PracticeTests expects from each lesson.
    @Test func sTurnsPassB6() throws { #expect(try Self.score("B6").passed) }
    @Test func linkedTurnsWithoutPushingPassB11() throws { #expect(try Self.score("B11").passed) }
    @Test func sTurnsAreNotStandingBalance() throws { #expect(try !Self.score("A2").passed) }
    @Test func sTurnsAreNotABasicStance() throws { #expect(try !Self.score("B1").passed) }

    /// PracticeTests waits for the early pass: B6 and B11 must pass well inside their recording time.
    @Test func sTurnsPassEarly() throws {
        #expect(try Self.score("B6", seconds: 20).passed)
        #expect(try Self.score("B11", seconds: 30).passed)
    }
}
