import Foundation

/// A lesson in the curriculum: our own text steps, optional YouTube videos, and an optional drill.
public struct Lesson: Codable, Identifiable, Hashable, Sendable {
    public enum Track: String, Codable, CaseIterable, Sendable {
        /// Part A: skateboard basics.
        case skateboard
        /// Part B: snowboard drills on a skateboard.
        case snowboard
    }

    public let id: String
    public let track: Track
    public let title: LocalizedText
    public let summary: LocalizedText
    public let steps: LocalizedList
    /// One small animation per step (same order as `steps`). Empty if the lesson has none.
    public let stepDemos: [StepDemo]
    public let commonMistakes: LocalizedList
    /// Extra coaching cues, shown under the steps. Often empty.
    public let tips: LocalizedList
    /// Curated videos. May be empty: the app then offers a YouTube search with `searchQuery`.
    public let videos: [Video]
    public let searchQuery: LocalizedText
    /// The measurable drill. `nil` means the rider marks the lesson done themselves.
    public let drill: DrillSpec?
    /// Mount modes that make sense for this drill.
    public let recommendedMounts: [MountMode]
    /// Optional lessons never block the next one.
    public let isOptional: Bool

    public init(
        id: String, track: Track, title: LocalizedText, summary: LocalizedText,
        steps: LocalizedList, stepDemos: [StepDemo] = [], commonMistakes: LocalizedList, tips: LocalizedList = .empty, videos: [Video] = [],
        searchQuery: LocalizedText, drill: DrillSpec? = nil,
        recommendedMounts: [MountMode] = MountMode.allCases, isOptional: Bool = false
    ) {
        self.id = id
        self.track = track
        self.title = title
        self.summary = summary
        self.steps = steps
        self.stepDemos = stepDemos
        self.commonMistakes = commonMistakes
        self.tips = tips
        self.videos = videos
        self.searchQuery = searchQuery
        self.drill = drill
        self.recommendedMounts = recommendedMounts
        self.isOptional = isOptional
    }

    enum CodingKeys: String, CodingKey {
        case id, track, title, summary, steps, stepDemos, commonMistakes, tips, videos, searchQuery, drill, recommendedMounts, isOptional
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        track = try c.decode(Track.self, forKey: .track)
        title = try c.decode(LocalizedText.self, forKey: .title)
        summary = try c.decode(LocalizedText.self, forKey: .summary)
        steps = try c.decode(LocalizedList.self, forKey: .steps)
        stepDemos = try c.decodeIfPresent([StepDemo].self, forKey: .stepDemos) ?? []
        commonMistakes = try c.decode(LocalizedList.self, forKey: .commonMistakes)
        tips = try c.decodeIfPresent(LocalizedList.self, forKey: .tips) ?? .empty
        videos = try c.decodeIfPresent([Video].self, forKey: .videos) ?? []
        searchQuery = try c.decode(LocalizedText.self, forKey: .searchQuery)
        drill = try c.decodeIfPresent(DrillSpec.self, forKey: .drill)
        recommendedMounts = try c.decodeIfPresent([MountMode].self, forKey: .recommendedMounts) ?? MountMode.allCases
        isOptional = try c.decodeIfPresent(Bool.self, forKey: .isOptional) ?? false
    }

    /// YouTube search for this lesson, in the given language.
    public func searchURL(_ language: Language = .preferred()) -> URL {
        var components = URLComponents(string: "https://www.youtube.com/results")!
        components.queryItems = [URLQueryItem(name: "search_query", value: searchQuery[language])]
        return components.url!
    }
}

/// A curated YouTube video. Played with the official embed player, never downloaded.
public struct Video: Codable, Hashable, Sendable {
    public let youtubeId: String
    public let startSec: Int?
    public let channel: String
    /// When a person last checked that the video is public and fits (yyyy-MM-dd).
    public let checkedAt: String

    public init(youtubeId: String, startSec: Int? = nil, channel: String, checkedAt: String) {
        self.youtubeId = youtubeId
        self.startSec = startSec
        self.channel = channel
        self.checkedAt = checkedAt
    }

    /// Privacy-enhanced embed URL.
    public var embedURL: URL {
        var components = URLComponents(string: "https://www.youtube-nocookie.com/embed/\(youtubeId)")!
        var items = [URLQueryItem(name: "playsinline", value: "1"), URLQueryItem(name: "rel", value: "0")]
        if let startSec { items.append(URLQueryItem(name: "start", value: String(startSec))) }
        components.queryItems = items
        return components.url!
    }
}

/// What the phone measures for a lesson, and the bar to pass it.
public struct DrillSpec: Codable, Hashable, Sendable {
    public enum Kind: String, Codable, CaseIterable, Sendable {
        /// Keep the board level (|roll| ≤ toleranceDeg) for `seconds`.
        case steady
        /// Stand on the board in the basic stance for `seconds`: weight centred heel to toe (average edge angle
        /// within ±2°) and steady (little wobble).
        case stance
        /// Hold an edge for `seconds`; on both edges if `bothEdges`.
        case edgeHold
        /// Rock heel ↔ toe `reps` times.
        case rocking
        /// `reps` clean edge changes.
        case edgeChange
        /// `reps` complete turns on one edge.
        case cTurn
        /// `reps` linked turns with steady rhythm. With `noFootDown`, a push or a foot down breaks the chain.
        case sTurn
        /// Quick pivot (kick turn): heading change of 45° within 1 s.
        case pivot
        /// `reps` turns that get tighter: the ride splits into wide, medium and tight thirds,
        /// each with shorter turns than the one before and a steady rhythm inside.
        case radiusLadder
        /// A full loop each way: heading rises and drops by at least 300° somewhere in the ride, on even edges.
        case figure8
        /// `reps` quick nose swings of 20° or more (pivoting on the back wheels), with an even beat.
        case ticTac
    }

    public let kind: Kind
    public let reps: Int?
    public let seconds: Double?
    public let toleranceDeg: Double?
    public let bothEdges: Bool?
    /// S-turns only: the linked turns must come without a push or a foot down in between
    /// (detected from acceleration, board mount only; see `PushDetector`).
    public let noFootDown: Bool?

    public init(kind: Kind, reps: Int? = nil, seconds: Double? = nil, toleranceDeg: Double? = nil,
                bothEdges: Bool? = nil, noFootDown: Bool? = nil) {
        self.kind = kind
        self.reps = reps
        self.seconds = seconds
        self.toleranceDeg = toleranceDeg
        self.bothEdges = bothEdges
        self.noFootDown = noFootDown
    }
}
