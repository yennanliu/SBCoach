import SBCoachKit
import SwiftUI

/// Debug screen: calibrate, watch the live edge angle and turning, record raw data as CSV.
struct SensorCheckView: View {
    @State private var calibration: Calibration?
    @State private var session = RideSession()
    @State private var isRecording = false
    @State private var savedFile: URL?
    @State private var saveError: String?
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
        .onDisappear { session.stop() }
    }

    private func live(_ calibration: Calibration) -> some View {
        let sample = session.latest
        return List {
            Section {
                EdgeGauge(roll: sample?.roll ?? 0, edge: session.edge)
                    .frame(height: 160)
                    .listRowInsets(EdgeInsets())
            }
            Section {
                LabeledContent("Edge angle", value: (sample?.roll ?? 0).formatted(.number.precision(.fractionLength(1))) + "°")
                LabeledContent("Turning", value: (sample?.yawRate ?? 0).formatted(.number.precision(.fractionLength(0))) + "°/s")
                LabeledContent("Heading", value: (sample?.heading ?? 0).formatted(.number.precision(.fractionLength(0))) + "°")
            }
            Section {
                Button(isRecording ? "Stop and save CSV" : "Record") { toggleRecording(calibration) }
                if let savedFile {
                    ShareLink(item: savedFile) { Label(savedFile.lastPathComponent, systemImage: "square.and.arrow.up") }
                }
                if let saveError {
                    Text(saveError).foregroundStyle(.red)
                }
            } footer: {
                Text("Recordings are saved on this device only. Share them to tune thresholds.")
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
                savedFile = SessionFiles.url(for: try SessionFiles.save(raw, calibration: calibration, label: "sensor-check"))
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

/// The board seen from behind, tilted by the edge angle: toe-side orange, heel-side blue.
struct EdgeGauge: View {
    let roll: Double
    let edge: BoardEdge

    var body: some View {
        VStack(spacing: 12) {
            Capsule()
                .fill(edge.color.gradient)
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
