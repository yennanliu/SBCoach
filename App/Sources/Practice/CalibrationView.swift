import SBCoachKit
import SwiftUI

/// Guided calibration: get on the board → stand still → lean onto the toes.
/// Spoken prompts, because the phone is under the board or in a pocket.
struct CalibrationView: View {
    let onCalibrated: (Calibration) -> Void

    private enum Phase: Equatable {
        case intro, getReady, still, lean, failed(Calibration.Failure)
    }

    @State private var phase = Phase.intro
    /// In `@State`, not observed: this screen only starts and stops it.
    @State private var recorder = MotionRecorder(simulation: .calibration)

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: symbol)
                .font(.system(size: 64))
                .foregroundStyle(.tint)
                .pulsing(phase != .intro)
            Text(title).font(.title2.bold()).multilineTextAlignment(.center)
            Text(detail).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Spacer()
            if phase == .intro {
                NavigationLink("Where do I put the phone?") { MountGuideView() }
            }
            if phase == .intro || isFailure {
                Button(isFailure ? "Try again" : "Start calibration") {
                    Task { await run() }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!recorder.isAvailable)
            }
        }
        .padding()
        .onDisappear { recorder.stop() }
    }

    private var isFailure: Bool {
        if case .failed = phase { return true } else { return false }
    }

    @MainActor
    private func run() async {
        phase = .getReady
        Speaker.shared.say(Prompt.getReady)
        try? await Task.sleep(seconds: 5)

        phase = .still
        Speaker.shared.say(Prompt.standStill)
        recorder.start()
        try? await Task.sleep(seconds: 3.5)
        let stillCount = recorder.samples.count

        phase = .lean
        Speaker.shared.say(Prompt.leanToes)
        try? await Task.sleep(seconds: 3)
        let all = recorder.stop()

        // Skip the first half second of each step: the rider is still settling.
        let settle = Int(MotionRecorder.rateHz / 2)
        let still = Array(all.prefix(stillCount).dropFirst(settle))
        let lean = Array(all.dropFirst(stillCount + settle))
        do {
            let calibration = try Calibration(still: still, toeLean: lean)
            Speaker.shared.say(Prompt.calibrated)
            onCalibrated(calibration)
        } catch let failure as Calibration.Failure {
            Speaker.shared.say(Prompt.failed)
            phase = .failed(failure)
        } catch {
            phase = .failed(.notEnoughData)
        }
    }

    private var symbol: String {
        switch phase {
        case .intro, .getReady: "figure.stand"
        case .still: "pause.circle"
        case .lean: "arrow.up.forward.circle"
        case .failed: "exclamationmark.triangle"
        }
    }

    private var title: LocalizedStringKey {
        switch phase {
        case .intro: "Calibrate"
        case .getReady: "Get on the board"
        case .still: "Stand still"
        case .lean: "Lean onto your toes and hold"
        case .failed: "Calibration failed"
        }
    }

    private var detail: LocalizedStringKey {
        switch phase {
        case .intro: "Place the phone, tap Start, then step on the board (on grass or carpet). Follow the voice: stand still, then lean onto your toes."
        case .getReady: "Step on in your riding stance."
        case .still: "Knees slightly bent, board level."
        case .lean: "Press your toes so the board tilts."
        case .failed(.notStill): "You moved while standing still. Try to stay level and quiet."
        case .failed(.leanTooSmall): "The toe lean was too small. Lean a bit more."
        case .failed(.notEnoughData): "Not enough sensor data. Try again."
        }
    }
}

/// Spoken prompts (content language, not the UI string catalog, so speech matches the lesson text).
enum Prompt {
    static let getReady = LocalizedText(en: "Get on the board.", zhTW: "請站上板子。")
    static let standStill = LocalizedText(en: "Stand still.", zhTW: "保持不動。")
    static let leanToes = LocalizedText(en: "Now lean onto your toes and hold.", zhTW: "現在壓腳尖，保持住。")
    static let calibrated = LocalizedText(en: "Calibrated.", zhTW: "校正完成。")
    static let failed = LocalizedText(en: "Calibration failed. Please try again.", zhTW: "校正失敗，請再試一次。")
}
