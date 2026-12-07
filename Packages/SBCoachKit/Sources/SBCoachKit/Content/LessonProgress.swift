import Foundation

/// One try at a lesson, as far as progress is concerned.
public struct AttemptOutcome: Hashable, Sendable {
    public let lessonId: String
    public let date: Date
    public let passed: Bool

    public init(lessonId: String, date: Date, passed: Bool) {
        self.lessonId = lessonId
        self.date = date
        self.passed = passed
    }
}

/// Pass and unlock rules from the plan:
/// - a drill lesson is passed when 2 of the last 3 attempts passed;
/// - a lesson without a drill is passed once the rider marks it done;
/// - a lesson is unlocked when every earlier, non-optional lesson is passed.
public struct LessonProgress: Sendable {
    public static let window = 3
    public static let required = 2

    private let catalog: LessonCatalog
    private let attemptsByLesson: [String: [AttemptOutcome]]

    public init(catalog: LessonCatalog, attempts: [AttemptOutcome]) {
        self.catalog = catalog
        self.attemptsByLesson = Dictionary(grouping: attempts, by: \.lessonId)
            .mapValues { $0.sorted { $0.date > $1.date } }
    }

    public func isPassed(_ lesson: Lesson) -> Bool {
        let attempts = attemptsByLesson[lesson.id] ?? []
        guard lesson.drill != nil else { return attempts.contains(where: \.passed) }
        return attempts.prefix(Self.window).filter(\.passed).count >= Self.required
    }

    public func isUnlocked(_ lesson: Lesson) -> Bool {
        for earlier in catalog.lessons {
            if earlier.id == lesson.id { return true }
            if !earlier.isOptional && !isPassed(earlier) { return false }
        }
        return false
    }

    /// Passed attempts among the last three, e.g. "1 of 2 needed".
    public func recentPasses(_ lesson: Lesson) -> Int {
        (attemptsByLesson[lesson.id] ?? []).prefix(Self.window).filter(\.passed).count
    }

    /// The first unlocked lesson that is not passed yet: where the rider should continue.
    public var current: Lesson? {
        catalog.lessons.first { isUnlocked($0) && !isPassed($0) && !$0.isOptional }
    }
}
