import Combine
import Foundation
import SBCoachKit

/// One try at a lesson: a scored drill run, or "mark as done" for lessons without a drill.
struct AttemptRecord: Codable, Identifiable, Equatable {
    var id = UUID()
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

    init(lessonId: String, date: Date = Date(), passed: Bool, score: Int? = nil,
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

/// Every attempt, kept in one JSON file in Application Support. A few hundred small records at most,
/// so the whole file is rewritten on each change; works on every supported iOS (SwiftData needs iOS 17).
final class AttemptStore: ObservableObject {
    static let shared = AttemptStore(file: AppDirectory.applicationSupport.appendingPathComponent(fileName))
    static let fileName = "attempts.json"

    /// Newest first.
    @Published private(set) var attempts: [AttemptRecord]
    /// Why the last save failed (disk full, file protection…), until a save works again or it is dismissed.
    /// The attempts stay in memory either way; the next successful save writes them all.
    @Published var saveError: String?
    private let file: URL

    init(file: URL) {
        self.file = file
        let saved = (try? Data(contentsOf: file)).flatMap { try? Self.decoder.decode([AttemptRecord].self, from: $0) }
        attempts = (saved ?? []).sorted { $0.date > $1.date }
    }

    func add(_ record: AttemptRecord) {
        attempts.insert(record, at: attempts.firstIndex { $0.date <= record.date } ?? attempts.endIndex)
        save()
    }

    /// The rider's self-check answers for one attempt, in `SelfCheckItem` order.
    func setSelfCheck(_ answers: Set<String>, for id: AttemptRecord.ID) {
        guard let i = attempts.firstIndex(where: { $0.id == id }) else { return }
        attempts[i].selfCheck = SelfCheckItem.allCases.map(\.rawValue).filter(answers.contains)
        save()
    }

    func record(_ id: AttemptRecord.ID) -> AttemptRecord? {
        attempts.first { $0.id == id }
    }

    var outcomes: [AttemptOutcome] { attempts.map(\.outcome) }

    /// Written at once, not on a timer: the app may be closed right after a run.
    /// A failure is published in `saveError` (shown by `RootView`), never ignored.
    private func save() {
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Self.encoder.encode(attempts).write(to: file, options: .atomic)
            saveError = nil
        } catch {
            saveError = error.localizedDescription
        }
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}
