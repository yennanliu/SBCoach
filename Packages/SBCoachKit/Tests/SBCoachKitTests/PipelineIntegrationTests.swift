import Foundation
import Testing
@testable import SBCoachKit

/// Integration tests: the whole chain the app runs after a ride, with the real bundled content and thresholds.
/// synthetic sensors → calibration → CSV file → decode → processing → analysis → drill result → self-check.
@Suite struct PipelineIntegrationTests {
    static let drillLessons = LessonCatalog.bundled.lessons.filter { $0.drill != nil }

    /// A few very different rides: standing still, linked S-turns, a long C-turn and a wobbly mess.
    static let rides: [(name: String, pieces: [Piece])] = [
        ("still", [Piece(duration: 25, roll: 0)]),
        ("s-turns", sTurns(count: 12, seconds: [2])),
        ("c-turn", [Piece(duration: 1, roll: 0), Piece(duration: 4, roll: 12, yaw: 40), Piece(duration: 1, roll: 0)]),
        ("wobble", (0..<40).map { Piece(duration: 0.5, roll: $0 % 2 == 0 ? 9 : -9, ramp: 0.2) }),
    ]

    /// Every drill, on every board and mount, scores any ride without crashing and gives a usable result.
    @Test(arguments: drillLessons)
    func everyDrillScoresAnyRide(lesson: Lesson) throws {
        let drill = try #require(lesson.drill)
        for board in BoardType.allCases {
            for mount in MountMode.allCases {
                for ride in Self.rides {
                    let analysis = try analyze(ride.pieces, board: board, mount: mount)
                    let result = DrillEvaluator.evaluate(drill, analysis)
                    let context = "\(lesson.id) \(board) \(mount) \(ride.name)"
                    #expect((0...100).contains(result.score), "\(context)")
                    #expect(result.passed == (result.tip == .greatJob), "\(context): one tip, and only great job on a pass")
                    for language in Language.allCases {
                        #expect(!result.tip.text[language].isEmpty, "\(context)")
                        for metric in result.metrics {
                            #expect(!metric.name[language].isEmpty, "\(context)")
                            #expect(metric.value.isFinite, "\(context) \(metric.name.en)")
                        }
                    }
                    // The self-check can always be shown next to the result.
                    for item in SelfCheckItem.allCases { _ = item.phoneVerdict(result) }
                }
            }
        }
    }

    /// A ride saved as CSV (as the app does) and read back (as History and sbcoach-analyze do) scores the same.
    @Test(arguments: drillLessons)
    func savedRecordingScoresLikeTheLiveRide(lesson: Lesson) throws {
        let drill = try #require(lesson.drill)
        var synthetic = SyntheticRide()
        synthetic.noiseDeg = 0.5
        let pieces = sTurns(count: 12, seconds: [2])
        let starts = pieces.indices.map { i in pieces[..<i].map(\.duration).reduce(0, +) }
        func piece(_ t: Double) -> Piece { pieces[starts.lastIndex { $0 <= t } ?? 0] }
        let raw = synthetic.samples(duration: pieces.map(\.duration).reduce(0, +),
                                    roll: { piece($0).roll }, yawRate: { piece($0).yaw }, along: { _ in 0 })
        let calibration = try synthetic.calibration()
        let profile = BoardProfiles.bundled.profile(board: .surfskate, mount: .board)

        let live = DrillEvaluator.evaluate(drill, RideAnalysis(raw: raw, calibration: calibration, profile: profile, mount: .board))

        let file = FileManager.default.temporaryDirectory.appendingPathComponent("pipeline-\(lesson.id)-\(UUID()).csv")
        defer { try? FileManager.default.removeItem(at: file) }
        try SampleCSV.encode(raw, calibration: calibration).write(to: file, atomically: true, encoding: .utf8)
        let recording = try SampleCSV.decodeRecording(String(contentsOf: file, encoding: .utf8))
        let saved = try #require(recording.calibration, "the file carries its calibration")
        #expect(recording.samples.count == raw.count)
        let replayed = DrillEvaluator.evaluate(drill, RideAnalysis(raw: recording.samples, calibration: saved, profile: profile, mount: .board))

        #expect(replayed.passed == live.passed, "\(lesson.id)")
        #expect(abs(replayed.score - live.score) <= 1, "\(lesson.id): \(live.score) live, \(replayed.score) from the file")
        #expect(replayed.tip == live.tip, "\(lesson.id)")
    }

    /// The learning path end to end: passing each drill twice unlocks the whole catalog, in order.
    @Test func passingEveryLessonUnlocksTheNext() {
        let catalog = LessonCatalog.bundled
        var attempts: [AttemptOutcome] = []
        var date = Date(timeIntervalSince1970: 0)
        for lesson in catalog.lessons {
            let progress = LessonProgress(catalog: catalog, attempts: attempts)
            #expect(progress.isUnlocked(lesson), "\(lesson.id) should be unlocked once everything before it is passed")
            if !lesson.isOptional { #expect(progress.current == lesson, "\(lesson.id) is where the rider continues") }
            for _ in 0..<(lesson.drill == nil ? 1 : LessonProgress.required) {
                date += 60
                attempts.append(AttemptOutcome(lessonId: lesson.id, date: date, passed: true))
            }
            #expect(LessonProgress(catalog: catalog, attempts: attempts).isPassed(lesson))
        }
        #expect(LessonProgress(catalog: catalog, attempts: attempts).current == nil, "nothing left to do")
    }

    /// Every lesson the training plan and the 4-week program point to exists in the catalog.
    @Test func plansPointToRealLessons() {
        let ids = Set(LessonCatalog.bundled.lessons.map(\.id))
        for block in TrainingPlan.weekly.sessions.flatMap(\.blocks) {
            if let id = block.lessonId { #expect(ids.contains(id), "\(id)") }
        }
        for week in FourWeekProgram.bundled.weeks {
            for id in week.exercises.flatMap(\.lessonIds) { #expect(ids.contains(id), "week \(week.number): \(id)") }
        }
    }
}
