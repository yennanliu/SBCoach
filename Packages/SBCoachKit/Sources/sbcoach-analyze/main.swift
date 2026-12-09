import Foundation
import SBCoachKit

// Usage:
//   swift run sbcoach-analyze <recording.csv> [--lesson B4] [--board surfskate|regular|longboard] [--mount board|pocket]
//     Prints the edge segments, edge changes, pushes and the drill result, to tune BoardProfiles.json on real rides.
//   swift run sbcoach-analyze --pushes <recording.csv>... [--board surfskate|regular|longboard]
//     Push-detection check (S-turn plan, risk R2): counts pushes in each file, then sums up the files
//     labelled by Sensor check as "_pushes.csv" and "_no-pushes.csv".

let usage = """
    usage: sbcoach-analyze <recording.csv> [--lesson B4] [--board surfskate|regular|longboard] [--mount board|pocket]
           sbcoach-analyze --pushes <recording.csv>... [--board surfskate|regular|longboard]
    """

var arguments = Array(CommandLine.arguments.dropFirst())
func option(_ name: String, default value: String) -> String {
    guard let i = arguments.firstIndex(of: name), i + 1 < arguments.count else { return value }
    defer { arguments.removeSubrange(i...(i + 1)) }
    return arguments[i + 1]
}
func flag(_ name: String) -> Bool {
    guard let i = arguments.firstIndex(of: name) else { return false }
    arguments.remove(at: i)
    return true
}

let pushStudy = flag("--pushes")
let lessonId = option("--lesson", default: "B4")
let board = BoardType(rawValue: option("--board", default: "surfskate")) ?? .surfskate
let requestedMount = MountMode(rawValue: option("--mount", default: "board")) ?? .board
// Push detection reads the board's own movement: the check always uses board-mount recordings.
if pushStudy && requestedMount != .board {
    print("note: --pushes works on board-mount recordings only; ignoring --mount \(requestedMount.rawValue)")
}
let mount = pushStudy ? .board : requestedMount
guard !arguments.isEmpty else {
    print(usage)
    exit(2)
}
let profile = BoardProfiles.bundled.profile(board: board, mount: mount)

func f(_ x: Double, _ digits: Int = 1) -> String { String(format: "%.\(digits)f", x) }

func load(_ path: String) throws -> (samples: [RawSample], calibration: Calibration) {
    let recording = try SampleCSV.decodeRecording(String(contentsOfFile: path, encoding: .utf8))
    guard let calibration = recording.calibration else {
        throw Failure("no '# calibration' line (record it with the app's Sensor check or a practice run)")
    }
    return (recording.samples, calibration)
}

struct Failure: Error, CustomStringConvertible {
    let description: String
    init(_ description: String) { self.description = description }
}

func analyze(_ path: String) throws {
    let (samples, calibration) = try load(path)
    let ride = RideAnalysis(raw: samples, calibration: calibration, profile: profile, mount: mount)

    print("\(samples.count) samples, \(f(ride.duration))s · \(board.rawValue) · \(mount.rawValue)")
    print("\nSegments:")
    for s in ride.segments {
        print("  \(s.edge.rawValue.padding(toLength: 5, withPad: " ", startingAt: 0)) \(f(s.start, 2))–\(f(s.end, 2))s  peak \(f(s.peakRoll))°  heading \(f(s.headingChange, 0))°")
    }
    print("\nEdge changes:")
    for c in ride.edgeChanges {
        print("  \(f(c.time, 2))s \(c.from.rawValue)→\(c.to.rawValue)  transition \(f(c.transitionSec, 2))s  \(c.isSmooth ? "smooth" : "-")")
    }
    print("\nPushes (experimental, board mount only):")
    if mount != .board {
        print("  skipped: in a pocket the phone moves with the body, not the board")
    } else if let events = PushDetector.events(samples, calibration: calibration, profile: profile) {
        if events.isEmpty { print("  none") }
        for e in events { print("  \(f(e.start, 2))–\(f(e.end, 2))s  peak \(f(e.peakG, 2)) g") }
    } else {
        print("  not available: this file has no acceleration (recorded with an older version)")
    }
    if let drill = LessonCatalog.bundled.lesson(id: lessonId)?.drill {
        let result = DrillEvaluator.evaluate(drill, ride)
        print("\n\(lessonId): score \(result.score) · \(result.passed ? "PASSED" : "not passed")")
        for m in result.metrics { print("  \(m.name.en): \(m.formatted)\(m.target.map { " (target \(f($0)))" } ?? "")") }
        print("  Tip: \(result.tip.text.en)")
    }
}

/// Per file: pushes found. Then, for labelled files: how often a "pushes" run had at least one push found,
/// and how often a "no-pushes" run had none. Both should be at least 90 %: B11 (S-turn, no foot down) relies on it.
func pushReport(_ paths: [String]) {
    var withPushes: [Int] = [], noPushes: [Int] = []
    for path in paths {
        let name = URL(fileURLWithPath: path).lastPathComponent
        do {
            let (samples, calibration) = try load(path)
            guard let events = PushDetector.events(samples, calibration: calibration, profile: profile) else {
                print("\(name): skipped, no acceleration")
                continue
            }
            print("\(name): \(events.count) push(es)\(events.isEmpty ? "" : " at " + events.map { f($0.start) + "s" }.joined(separator: ", "))")
            if name.hasSuffix("_no-pushes.csv") { noPushes.append(events.count) }
            else if name.hasSuffix("_pushes.csv") { withPushes.append(events.count) }
        } catch {
            print("\(name): error: \(error)")
        }
    }
    func share(_ hits: Int, _ total: Int) -> String { total == 0 ? "–" : "\(hits)/\(total) (\(hits * 100 / total) %)" }
    print("\nLabelled runs (\(board.rawValue)):")
    print("  with pushes, at least one found: \(share(withPushes.filter { $0 > 0 }.count, withPushes.count))")
    print("  no pushes, none found:           \(share(noPushes.filter { $0 == 0 }.count, noPushes.count))")
}

if pushStudy {
    pushReport(arguments)
} else {
    do {
        try analyze(arguments[0])
    } catch {
        print("error: \(error)")
        exit(1)
    }
}
