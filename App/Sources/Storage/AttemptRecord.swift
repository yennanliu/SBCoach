import Foundation
import SBCoachKit
import SwiftData

/// One try at a lesson: a scored drill run, or "mark as done" for lessons without a drill.
@Model
final class AttemptRecord {
    var lessonId: String
    var date: Date
    var passed: Bool
    /// 0–100 for drill runs, nil for "mark as done".
    var score: Int?
    var boardRaw: String
    var mountRaw: String
    /// Name of the raw-sensor CSV file in Documents/Sessions, if one was saved.
    var csvFileName: String?
    /// The rider's yes answers to the self-check (`SelfCheckItem` raw values); nil until they answer.
    var selfCheck: [String]?

    init(lessonId: String, date: Date = .now, passed: Bool, score: Int? = nil,
         board: BoardType, mount: MountMode, csvFileName: String? = nil) {
        self.lessonId = lessonId
        self.date = date
        self.passed = passed
        self.score = score
        self.boardRaw = board.rawValue
        self.mountRaw = mount.rawValue
        self.csvFileName = csvFileName
    }

    var outcome: AttemptOutcome {
        AttemptOutcome(lessonId: lessonId, date: date, passed: passed)
    }
}
