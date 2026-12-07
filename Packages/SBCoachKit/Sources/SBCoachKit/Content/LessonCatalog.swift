import Foundation

/// The ordered curriculum (A0–A6, then B1–B6), loaded from the bundled `lessons.json`.
public struct LessonCatalog: Sendable {
    public let lessons: [Lesson]

    public init(lessons: [Lesson]) {
        self.lessons = lessons
    }

    public init(data: Data) throws {
        self.lessons = try JSONDecoder().decode([Lesson].self, from: data)
    }

    /// The curriculum shipped with the app.
    public static let bundled: LessonCatalog = {
        guard let url = Bundle.module.url(forResource: "lessons", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let catalog = try? LessonCatalog(data: data)
        else { fatalError("lessons.json is missing or invalid") }
        return catalog
    }()

    public func lesson(id: String) -> Lesson? {
        lessons.first { $0.id == id }
    }

    public func lessons(in track: Lesson.Track) -> [Lesson] {
        lessons.filter { $0.track == track }
    }

    /// The lesson after `id`, if any.
    public func next(after id: String) -> Lesson? {
        guard let index = lessons.firstIndex(where: { $0.id == id }), index + 1 < lessons.count else { return nil }
        return lessons[index + 1]
    }
}
