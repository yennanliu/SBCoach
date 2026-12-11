import SBCoachKit
import SwiftUI

/// One practice run: calibrate → countdown → ride (sound cues, early finish on pass) → results.
struct PracticeView: View {
    let lesson: Lesson
    let drill: DrillSpec

    @EnvironmentObject private var store: AttemptStore
    @AppStorage(SettingsKey.board) private var board: BoardType = .surfskate
    @AppStorage(SettingsKey.mount) private var mount: MountMode = .pocket

    private enum Stage {
        case calibrate
        case ready(Calibration)
        case riding(Calibration)
        case result(PracticeOutcome, Calibration)
        /// The recording has holes (the app was suspended): nothing to score.
        case interrupted(Calibration)
    }

    @State private var stage = Stage.calibrate
    /// In `@State`, not observed: only `LiveGauge` redraws with the live readings.
    @State private var session = RideSession()
    @State private var elapsed = 0.0
    @State private var stopRequested = false
    @State private var rideTask: Task<Void, Never>?
    @State private var showHoldHint = false
    /// False once the screen is gone: a calibration finishing late must not start a ride.
    @State private var isVisible = false

    var body: some View {
        Group {
            switch stage {
            case .calibrate:
                CalibrationView(ridesNext: true) { calibrated($0) }
            case .ready(let calibration):
                ready(calibration)
            case .riding:
                riding
            case .result(let outcome, let calibration):
                ResultsView(lesson: lesson, outcome: outcome) { tryAgain(calibration) }
            case .interrupted(let calibration):
                interrupted(calibration)
            }
        }
        .navigationTitle(lesson.title.current)
        .navigationBarTitleDisplayMode(.inline)
        // Screen-on in a pocket, a touch on Back would end the ride.
        .navigationBarBackButtonHidden(rideTask != nil)
        .onAppear {
            isVisible = true
            Feedback.keepScreenAwake(true)
        }
        .onDisappear {
            isVisible = false
            rideTask?.cancel()
            session.stop()
            Feedback.keepScreenAwake(false)
        }
    }

    // MARK: - Stages

    private func ready(_ calibration: Calibration) -> some View {
        VStack(spacing: 20) {
            Spacer(minLength: 0)
            DrillDemoView(kind: drill.kind, detailed: false)
            HStack(spacing: 8) {
                Image(systemName: "target")
                Text("Goal").textCase(.uppercase)
            }
            .font(.caption.weight(.heavy))
            .foregroundColor(Theme.sunset)
            Text(drill.goal.current)
                .font(.system(.title2, design: .rounded).weight(.heavy))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Text("Tap Go, put the phone in place, and start when you hear \"go\". The run ends by itself after \(Int(drill.recordingSeconds)) seconds, or as soon as you pass.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
            Button {
                startRide(calibration)
            } label: {
                Label("Go", systemImage: "play.fill")
            }
            .buttonStyle(.primary)
            .accessibilityLabel(Text("Go"))
            .disabled(rideTask != nil)
        }
        .padding()
    }

    private var riding: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)
            ZStack {
                GradientRing(progress: min(elapsed / drill.recordingSeconds, 1), lineWidth: 14) {
                    VStack(spacing: 4) {
                        Text(verbatim: TimeText.minuteSecond(elapsed))
                            .font(.system(size: 52, weight: .heavy, design: .rounded).monospacedDigit())
                        Text("Riding").textCase(.uppercase)
                            .font(.caption.weight(.heavy))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(width: 230, height: 230)
            .accessibilityElement(children: .combine)
            LiveGauge(session: session)
                .frame(height: 120)
            Spacer(minLength: 0)
            if showHoldHint {
                Text("Press and hold to stop.").font(.footnote).foregroundColor(.secondary)
            }
            // Press and hold, so a phone in a pocket, screen on, can't stop the ride by itself.
            Button(role: .destructive) {
                if UIAccessibility.isVoiceOverRunning { stopRequested = true } else { showHoldHint = true }
            } label: {
                Label("Hold to stop", systemImage: "stop.fill")
                    .font(.headline.weight(.heavy))
                    .frame(maxWidth: .infinity, minHeight: 54)
            }
            .buttonStyle(.bordered)
            .clipShape(Capsule())
            .simultaneousGesture(LongPressGesture(minimumDuration: 0.8).onEnded { _ in stopRequested = true })
            .accessibilityLabel(Text("Stop"))
        }
        .padding()
    }

    private func interrupted(_ calibration: Calibration) -> some View {
        VStack(spacing: 20) {
            Spacer(minLength: 0)
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 64))
                .foregroundColor(Theme.sunset)
            Text("Recording stopped").font(.title2.bold())
            Text("SBCoach got no motion data for part of the ride, so it wasn't scored. You can lock the screen, but keep SBCoach open: don't switch to another app.")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
            Button("Try again") { tryAgain(calibration) }
                .buttonStyle(.primary)
        }
        .padding()
    }

    // MARK: - Run

    /// In a pocket the rider can't tap Go without taking the phone out, which moves it and spoils the
    /// calibration: the ride starts by itself. Under the board the phone stays put, so Go waits for a tap.
    private func calibrated(_ calibration: Calibration) {
        stage = .ready(calibration)
        if mount == .pocket && isVisible { startRide(calibration) }
    }

    /// After a pocket ride the phone came out to show the results: calibrate again once it is back in.
    private func tryAgain(_ calibration: Calibration) {
        stage = mount == .pocket ? .calibrate : .ready(calibration)
    }

    /// Starts the countdown and the ride. Keeps the app running from now, even if the screen locks
    /// (called synchronously, so calibration's background audio hands over without a gap).
    private func startRide(_ calibration: Calibration) {
        guard rideTask == nil else { return }
        BackgroundAudio.shared.begin()
        rideTask = Task {
            await ride(calibration)
            BackgroundAudio.shared.end()
            rideTask = nil
        }
    }

    @MainActor
    private func ride(_ calibration: Calibration) async {
        let profile = BoardProfiles.bundled.profile(board: board, mount: mount)
        Speaker.shared.say(Prompt.countdown)
        try? await Task.sleep(seconds: 4)
        guard !Task.isCancelled else { return }

        stopRequested = false
        showHoldHint = false
        elapsed = 0
        session.onEdge = { _ in Feedback.tick() }
        session.start(calibration: calibration, profile: profile)
        stage = .riding(calibration)

        // Uptime is monotonic: a wall-clock change mid-run cannot shorten or stretch the recording.
        let start = ProcessInfo.processInfo.systemUptime
        var checks = 0
        while !Task.isCancelled && !stopRequested && elapsed < drill.recordingSeconds {
            try? await Task.sleep(seconds: 0.5)
            elapsed = ProcessInfo.processInfo.systemUptime - start
            // Every 2 s, check whether the drill is already passed.
            checks += 1
            if checks % 4 == 0,
               DrillEvaluator.evaluate(drill, liveRide(calibration: calibration, profile: profile)).passed {
                break
            }
        }
        guard !Task.isCancelled else { return }
        finish(calibration: calibration, profile: profile, seconds: ProcessInfo.processInfo.systemUptime - start)
    }

    /// The ride, with pushes only when the drill needs them (B11) and the phone is on the board.
    private func analysis(raw: [RawSample], samples: [BoardSample], calibration: Calibration, profile: BoardProfile) -> RideAnalysis {
        let pushes = drill.noFootDown == true && mount == .board
            ? PushDetector.events(raw, calibration: calibration, profile: profile) : nil
        return RideAnalysis(samples: samples, profile: profile, pushes: pushes)
    }

    /// The ride so far, while recording.
    private func liveRide(calibration: Calibration, profile: BoardProfile) -> RideAnalysis {
        analysis(raw: session.recorder.samples, samples: session.boardSamples, calibration: calibration, profile: profile)
    }

    @MainActor
    private func finish(calibration: Calibration, profile: BoardProfile, seconds: Double) {
        let (raw, samples) = session.stop()
        guard RecordingCheck.isComplete(raw, seconds: seconds, rateHz: MotionRecorder.rateHz) else {
            Speaker.shared.say(Prompt.interrupted)
            stage = .interrupted(calibration)
            return
        }
        let ride = analysis(raw: raw, samples: samples, calibration: calibration, profile: profile)
        let result = DrillEvaluator.evaluate(drill, ride)
        let file = try? SessionFiles.save(raw, calibration: calibration, label: lesson.id)

        let record = AttemptRecord(lessonId: lesson.id, passed: result.passed, score: result.score,
                                   board: board, mount: mount, csvFileName: file)
        store.add(record)
        Speaker.shared.say(result.passed ? Prompt.passed : result.tip.text)
        stage = .result(PracticeOutcome(ride: ride, result: result, recordID: record.id), calibration)
    }
}

/// What the results screen shows.
struct PracticeOutcome {
    let ride: RideAnalysis
    let result: DrillResult
    /// The saved attempt, so the self-check answers can be stored with it.
    let recordID: AttemptRecord.ID
}

/// The live edge gauge while riding: the only part of the screen that redraws with every reading.
private struct LiveGauge: View {
    @ObservedObject var session: RideSession

    var body: some View {
        EdgeGauge(roll: session.latest?.roll ?? 0, edge: session.edge)
    }
}
