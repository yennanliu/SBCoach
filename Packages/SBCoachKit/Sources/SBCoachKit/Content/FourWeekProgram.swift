import Foundation

/// A 4-week progression from stance to snowboard-style S-turns, each week a few exercises
/// linked to the lessons that train them. Loaded from the bundled `program.json`.
public struct FourWeekProgram: Codable, Equatable, Sendable {
    public struct Exercise: Codable, Hashable, Sendable {
        public let title: LocalizedText
        public let steps: LocalizedList
        /// A caution or tip under the steps, if any.
        public let note: LocalizedText?
        /// Lessons that train this exercise, in the order to try them.
        public let lessonIds: [String]
    }

    public struct Week: Codable, Hashable, Identifiable, Sendable {
        /// 1…4.
        public let number: Int
        public let title: LocalizedText
        public let focus: LocalizedText
        public let exercises: [Exercise]
        /// How to know the week is done. Empty if the week has none.
        public let success: LocalizedList
        public var id: Int { number }
    }

    public let weeks: [Week]

    /// Every lesson a week links to, in order, without repeats.
    public func lessonIds(week: Int) -> [String] {
        var seen = Set<String>()
        return (weeks.first { $0.number == week }?.exercises ?? []).flatMap(\.lessonIds).filter { seen.insert($0).inserted }
    }

    /// The program shipped with the app.
    public static let bundled: FourWeekProgram = {
        guard let url = Bundle.module.url(forResource: "program", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let program = try? JSONDecoder().decode(FourWeekProgram.self, from: data)
        else { fatalError("program.json is missing or invalid") }
        return program
    }()
}
