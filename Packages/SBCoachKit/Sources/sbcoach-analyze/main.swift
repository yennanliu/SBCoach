import Foundation
import SBCoachKit

// Usage: swift run sbcoach-analyze <recording.csv> [--lesson B4] [--board surfskate|regular|longboard] [--mount board|pocket]
// Prints the edge segments, edge changes and the drill result, to tune BoardProfiles.json on real rides.

var arguments = Array(CommandLine.arguments.dropFirst())
func option(_ name: String, default value: String) -> String {
    guard let i = arguments.firstIndex(of: name), i + 1 < arguments.count else { return value }
    defer { arguments.removeSubrange(i...(i + 1)) }
    return arguments[i + 1]
}

let lessonId = option("--lesson", default: "B4")
let board = BoardType(rawValue: option("--board", default: "surfskate")) ?? .surfskate
let mount = MountMode(rawValue: option("--mount", default: "board")) ?? .board
guard let path = arguments.first else {
    print("usage: sbcoach-analyze <recording.csv> [--lesson B4] [--board surfskate|regular|longboard] [--mount board|pocket]")
    exit(2)
}

do {
    let recording = try SampleCSV.decodeRecording(String(contentsOfFile: path, encoding: .utf8))
    guard let calibration = recording.calibration else {
        print("error: the file has no '# calibration' line (record it with the app's Sensor check or a practice run)")
        exit(1)
    }
    let profile = BoardProfiles.bundled.profile(board: board, mount: mount)
    let ride = RideAnalysis(samples: MotionProcessor.process(recording.samples, calibration: calibration), profile: profile)

    func f(_ x: Double, _ digits: Int = 1) -> String { String(format: "%.\(digits)f", x) }
    print("\(recording.samples.count) samples, \(f(ride.duration))s · \(board.rawValue) · \(mount.rawValue)")
    print("\nSegments:")
    for s in ride.segments {
        print("  \(s.edge.rawValue.padding(toLength: 5, withPad: " ", startingAt: 0)) \(f(s.start, 2))–\(f(s.end, 2))s  peak \(f(s.peakRoll))°  heading \(f(s.headingChange, 0))°")
    }
    print("\nEdge changes:")
    for c in ride.edgeChanges {
        print("  \(f(c.time, 2))s \(c.from.rawValue)→\(c.to.rawValue)  transition \(f(c.transitionSec, 2))s  \(c.isSmooth ? "smooth" : "-")")
    }
    if let drill = LessonCatalog.bundled.lesson(id: lessonId)?.drill {
        let result = DrillEvaluator.evaluate(drill, ride)
        print("\n\(lessonId): score \(result.score) · \(result.passed ? "PASSED" : "not passed")")
        for m in result.metrics { print("  \(m.name.en): \(m.formatted)\(m.target.map { " (target \(f($0)))" } ?? "")") }
        print("  Tip: \(result.tip.text.en)")
    }
} catch {
    print("error: \(error)")
    exit(1)
}
