import SBCoachKit
import SwiftUI

/// Debug screen: calibrate, watch the live edge angle and turning, record raw data as CSV.
struct SensorCheckView: View {
    @State private var calibration: Calibration?
    @State private var session = RideSession()
    @State private var isRecording = false
    @State private var savedFile: URL?
    @State private var saveError: String?
    @State private var runKind = RunKind.free
    @AppStorage(SettingsKey.board) private var board: BoardType = .surfskate
    @AppStorage(SettingsKey.mount) private var mount: MountMode = .pocket

    private var profile: BoardProfile { BoardProfiles.bundled.profile(board: board, mount: mount) }

    var body: some View {
        Group {
            if let calibration {
                live(calibration)
            } else {
                CalibrationView { calibration = $0 }
            }
        }
        .navigationTitle("Sensor check")
        // Keeps reading with the screen locked, to test a phone in a pocket.
        .onAppear { BackgroundAudio.shared.begin() }
        .onDisappear {
            session.stop()
            BackgroundAudio.shared.end()
        }
    }

    private func live(_ calibration: Calibration) -> some View {
        List {
            // Only LiveReadings reads the 100 Hz samples, so only it redraws on every sample.
            // Redrawing the whole list that often made taps on the controls below get lost.
            LiveReadings(session: session)
            Section {
                Picker("This run", selection: $runKind) {
                    ForEach(RunKind.allCases, id: \.self) { Text($0.title) }
                }
                .pickerStyle(.segmented)
                .disabled(isRecording)
                Button(isRecording ? "Stop and save CSV" : "Record") { toggleRecording(calibration) }
                if let savedFile {
                    ShareButton(url: savedFile) { Label(savedFile.lastPathComponent, systemImage: "square.and.arrow.up") }
                }
                if let saveError {
                    Text(saveError).foregroundStyle(.red)
                }
            } footer: {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Recordings are saved on this device only. Share them to tune thresholds.")
                    if runKind != .free {
                        Text("Phone on the board. Ride for 20–30 s. With pushes: push or put a foot down a few times. No pushes: keep both feet on the board. These runs test whether the app can tell when you push.")
                    }
                }
            }
            Section {
                Button("Recalibrate") {
                    session.stop()
                    isRecording = false
                    self.calibration = nil
                }
            }
        }
        .onAppear { if !session.isRunning { session.start(calibration: calibration, profile: profile) } }
    }

    private func toggleRecording(_ calibration: Calibration) {
        if isRecording {
            let (raw, _) = session.stop()
            isRecording = false
            do {
                savedFile = SessionFiles.url(for: try SessionFiles.save(raw, calibration: calibration, label: runKind.rawValue))
            } catch {
                saveError = error.localizedDescription
            }
            session.start(calibration: calibration, profile: profile)
        } else {
            session.stop()
            session.start(calibration: calibration, profile: profile)
            isRecording = true
            savedFile = nil
        }
    }
}

/// The live gauge and numbers: the only part of Sensor check that changes with every sample.
private struct LiveReadings: View {
    @ObservedObject var session: RideSession

    var body: some View {
        let sample = session.latest
        Section {
            EdgeGauge(roll: sample?.roll ?? 0, edge: session.edge)
                .frame(height: 160)
                .listRowInsets(EdgeInsets())
        }
        Section {
            ValueRow("Edge angle", value: (sample?.roll ?? 0).formatted(.number.precision(.fractionLength(1))) + "°")
            ValueRow("Turning", value: (sample?.yawRate ?? 0).formatted(.number.precision(.fractionLength(0))) + "°/s")
            ValueRow("Heading", value: (sample?.heading ?? 0).formatted(.number.precision(.fractionLength(0))) + "°")
        }
    }
}

/// What a sensor-check recording is for. The raw value ends the file name, so labelled runs
/// can be analysed together (`sbcoach-analyze --pushes`, S-turn plan risk R2).
enum RunKind: String, CaseIterable {
    case free = "sensor-check"
    case withPushes = "pushes"
    case noPushes = "no-pushes"

    var title: LocalizedStringKey {
        switch self {
        case .free: "Free ride"
        case .withPushes: "With pushes"
        case .noPushes: "No pushes"
        }
    }
}

/// The board seen from behind, tilted by the edge angle: toe-side orange, heel-side blue.
struct EdgeGauge: View {
    let roll: Double
    let edge: BoardEdge

    var body: some View {
        VStack(spacing: 12) {
            Capsule()
                .fill(LinearGradient(colors: [edge.color.opacity(0.75), edge.color], startPoint: .top, endPoint: .bottom))
                .frame(width: 200, height: 14)
                .rotationEffect(.degrees(-roll))
                .animation(.easeOut(duration: 0.1), value: roll)
            Text(edge.label).font(.headline).foregroundStyle(edge.color)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text("\(Int(roll.rounded())) degrees"))
    }
}

extension BoardEdge {
    var color: Color {
        switch self {
        case .toe: .orange
        case .heel: .blue
        case .flat: .gray
        }
    }

    var label: LocalizedStringKey {
        switch self {
        case .toe: "Toe edge"
        case .heel: "Heel edge"
        case .flat: "Flat"
        }
    }
}
