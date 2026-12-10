import Foundation
import SBCoachKit
import Testing
@testable import SBCoach

@Suite struct SessionFilesTests {
    @Test func savesARecordingThatCanBeReadBack() throws {
        let samples = SimulatedMotionTests.play(.ride, seconds: 3)
        let calibration = try SimulatedMotionTests.calibrate()
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let name = try SessionFiles.save(samples, calibration: calibration, label: "UNIT-TEST", date: date)
        let url = SessionFiles.url(for: name)
        defer { try? FileManager.default.removeItem(at: url) }

        #expect(name.hasSuffix("_UNIT-TEST.csv"))
        #expect(name.range(of: #"^\d{4}-\d{2}-\d{2}_\d{6}_"#, options: .regularExpression) != nil, "\(name)")
        #expect(url.deletingLastPathComponent().lastPathComponent == "Sessions")

        let recording = try SampleCSV.decodeRecording(String(contentsOf: url, encoding: .utf8))
        #expect(recording.samples.count == samples.count)
        let saved = try #require(recording.calibration)
        #expect(saved.level.angle(to: calibration.level) < 0.01)
        #expect(saved.rollAxis.angle(to: calibration.rollAxis) < 0.01)
    }
}

@Suite struct AttemptStoreTests {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("attempts-\(UUID()).json")

    @Test func savesAndReloadsAttempts() throws {
        defer { try? FileManager.default.removeItem(at: file) }
        let store = AttemptStore(file: file)
        #expect(store.attempts.isEmpty, "no file yet: no attempts")

        let early = AttemptRecord(lessonId: "A0", date: Date(timeIntervalSince1970: 1_000), passed: true,
                                  board: .surfskate, mount: .pocket)
        let late = AttemptRecord(lessonId: "B6", date: Date(timeIntervalSince1970: 2_000), passed: true, score: 92,
                                 board: .regular, mount: .board, csvFileName: "x.csv")
        store.add(early)
        store.add(late)
        #expect(store.attempts.map(\.lessonId) == ["B6", "A0"], "newest first")
        store.setSelfCheck([SelfCheckItem.allCases[1].rawValue, SelfCheckItem.allCases[0].rawValue], for: late.id)

        // A new store reads the same file: what the app sees after a relaunch.
        let reloaded = AttemptStore(file: file)
        #expect(reloaded.attempts.map(\.id) == [late.id, early.id])
        let b6 = try #require(reloaded.record(late.id))
        #expect(b6.score == 92 && b6.passed)
        #expect(BoardType(rawValue: b6.boardRaw) == .regular)
        #expect(MountMode(rawValue: b6.mountRaw) == .board)
        #expect(b6.csvFileName == "x.csv")
        #expect(b6.selfCheck == [SelfCheckItem.allCases[0].rawValue, SelfCheckItem.allCases[1].rawValue],
                "answers are kept in self-check order")
        #expect(reloaded.record(early.id)?.score == nil, "mark as done has no score")
    }

    @Test func olderAttemptsAddedLaterStaySorted() {
        defer { try? FileManager.default.removeItem(at: file) }
        let store = AttemptStore(file: file)
        for (id, seconds) in [("A", 3_000.0), ("B", 1_000), ("C", 2_000)] {
            store.add(AttemptRecord(lessonId: id, date: Date(timeIntervalSince1970: seconds), passed: false,
                                    board: .surfskate, mount: .pocket))
        }
        #expect(store.attempts.map(\.lessonId) == ["A", "C", "B"])
    }

    @Test func aDamagedFileStartsEmptyInsteadOfCrashing() throws {
        defer { try? FileManager.default.removeItem(at: file) }
        try Data("not json".utf8).write(to: file)
        let store = AttemptStore(file: file)
        #expect(store.attempts.isEmpty)
        store.add(AttemptRecord(lessonId: "A0", passed: true, board: .surfskate, mount: .pocket))
        #expect(AttemptStore(file: file).attempts.count == 1, "the next save replaces the damaged file")
    }

    /// A failed write is reported, not swallowed; the attempt stays in memory and the next good save keeps it.
    @Test func aFailedSaveIsReportedAndRecovered() throws {
        // A regular file where the store's folder should be: creating the folder fails.
        let blocker = FileManager.default.temporaryDirectory.appendingPathComponent("blocker-\(UUID())")
        try Data().write(to: blocker)
        defer { try? FileManager.default.removeItem(at: blocker) }
        let store = AttemptStore(file: blocker.appendingPathComponent("attempts.json"))

        store.add(AttemptRecord(lessonId: "A0", passed: true, board: .surfskate, mount: .pocket))
        #expect(store.saveError != nil, "the failure is published for the alert")
        #expect(store.attempts.count == 1, "the attempt is kept in memory")

        try FileManager.default.removeItem(at: blocker)
        store.add(AttemptRecord(lessonId: "A1", passed: true, board: .surfskate, mount: .pocket))
        #expect(store.saveError == nil, "a save that works clears the error")
        #expect(AttemptStore(file: blocker.appendingPathComponent("attempts.json")).attempts.count == 2,
                "both attempts reach the file")
        try? FileManager.default.removeItem(at: blocker)
    }

    @Test func selfCheckForAnUnknownAttemptIsIgnored() {
        defer { try? FileManager.default.removeItem(at: file) }
        let store = AttemptStore(file: file)
        store.setSelfCheck(["x"], for: UUID())
        #expect(store.attempts.isEmpty)
    }

    /// The app's records drive lesson unlocking through `outcome`.
    @Test func recordsUnlockLessons() throws {
        let catalog = LessonCatalog.bundled
        let a0 = try #require(catalog.lesson(id: "A0")), a1 = try #require(catalog.lesson(id: "A1"))
        #expect(!LessonProgress(catalog: catalog, attempts: []).isUnlocked(a1))

        let record = AttemptRecord(lessonId: "A0", passed: true, board: .surfskate, mount: .pocket)
        let progress = LessonProgress(catalog: catalog, attempts: [record.outcome])
        #expect(progress.isPassed(a0))
        #expect(progress.isUnlocked(a1))
        #expect(record.outcome == AttemptOutcome(lessonId: "A0", date: record.date, passed: true))
    }
}
