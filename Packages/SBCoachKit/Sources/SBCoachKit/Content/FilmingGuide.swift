import Foundation

/// How to film a practice run, and what to look for in the video (issue #7, tip 1).
/// The phone under the board can't see the body, so this is how riders check their posture until V2 video analysis.
/// Loaded from the bundled `filming-guide.json`.
public struct FilmingGuide: Codable, Equatable, Sendable {
    /// One thing to check in the video: what it should look like, and what to do if it doesn't.
    public struct Check: Codable, Equatable, Hashable, Sendable {
        public let title: LocalizedText
        public let good: LocalizedText
        public let fix: LocalizedText
    }

    /// Where to put the camera and how to record.
    public let setup: LocalizedList
    /// Checks for the front view.
    public let front: [Check]
    /// Checks for the side view.
    public let side: [Check]

    /// The guide shipped with the app.
    public static let bundled: FilmingGuide = {
        guard let url = Bundle.module.url(forResource: "filming-guide", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let guide = try? JSONDecoder().decode(FilmingGuide.self, from: data)
        else { fatalError("filming-guide.json is missing or invalid") }
        return guide
    }()
}
