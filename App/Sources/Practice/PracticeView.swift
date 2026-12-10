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
    }

    @State private var stage = Stage.calibrate
    /// In `@State`, not observed: only `LiveGauge` redraws with the live readings.
    @State private var session = RideSession()
    @State private var elapsed = 0.0
    @State private var stopRequested = false
    @State private var rideTask: Task<Void, Never>?

    var body: some View {
        Group {
            switch stage {
            case .calibrate:
                CalibrationView { stage = .ready($0) }
            case .ready(let calibration):
                ready(calibration)
            case .riding:
                riding
            case .result(let outcome, let calibration):
                ResultsView(lesson: lesson, outcome: outcome) {
                    stage = .ready(calibration)
                }
            }
        }
        .navigationTitle(lesson.title.current)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { Feedback.keepScreenAwake(true) }
        .onDisappear {
            rideTask?.cancel()
            session.stop()
            Feedback.keepScreenAwake(false)
        }
    }

    // MARK: - Stages

    private func ready(_ calibration: Calibration) -> some View {
        VStack(spacing: 24) {
            Spacer()
            DrillDemoView(kind: drill.kind, detailed: false)
            Text(drill.goal.current).font(.title3.bold()).multilineTextAlignment(.center)
            Text("Tap Go, put the phone in place, and start when you hear \"go\". The run ends by itself after \(Int(drill.recordingSeconds)) seconds, or as soon as you pass.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
            Button {
                rideTask = Task { await ride(calibration) }
            } label: {
                Text("Go").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding()
    }

    private var riding: some View {
        VStack(spacing: 24) {
            LiveGauge(session: session)
                .frame(height: 200)
            ProgressView(value: min(elapsed / drill.recordingSeconds, 1))
            Text(verbatim: TimeText.minuteSecond(elapsed))
                .font(.largeTitle.monospacedDigit())
            Spacer()
            Button(role: .destructive) {
                stopRequested = true
            } label: {
                Text("Stop").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
        .padding()
    }

    // MARK: - Run

    @MainActor
    private func ride(_ calibration: Calibration) async {
        let profile = BoardProfiles.bundled.profile(board: board, mount: mount)
        Speaker.shared.say(Prompt.countdown)
        try? await Task.sleep(seconds: 4)
        guard !Task.isCancelled else { return }

        stopRequested = false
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
        finish(calibration: calibration, profile: profile)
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
    private func finish(calibration: Calibration, profile: BoardProfile) {
        let (raw, samples) = session.stop()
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
