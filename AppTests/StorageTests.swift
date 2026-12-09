import Foundation
import SBCoachKit
import SwiftData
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

@MainActor
@Suite struct AttemptRecordTests {
    let container: ModelContainer

    init() throws {
        container = try ModelContainer(for: AttemptRecord.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    @Test func storesAndFetchesAttempts() throws {
        let context = container.mainContext
        let record = AttemptRecord(lessonId: "B6", passed: true, score: 92, board: .regular, mount: .board, csvFileName: "x.csv")
        record.selfCheck = [SelfCheckItem.allCases[0].rawValue]
        context.insert(record)
        context.insert(AttemptRecord(lessonId: "A0", passed: true, board: .surfskate, mount: .pocket))
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<AttemptRecord>(sortBy: [SortDescriptor(\.lessonId)]))
        #expect(fetched.map(\.lessonId) == ["A0", "B6"])
        let b6 = fetched[1]
        #expect(b6.score == 92 && b6.passed)
        #expect(BoardType(rawValue: b6.boardRaw) == .regular)
        #expect(MountMode(rawValue: b6.mountRaw) == .board)
        #expect(b6.csvFileName == "x.csv")
        #expect(b6.selfCheck == [SelfCheckItem.allCases[0].rawValue])
        #expect(fetched[0].score == nil, "mark as done has no score")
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
