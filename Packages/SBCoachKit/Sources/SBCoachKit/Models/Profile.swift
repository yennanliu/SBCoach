import Foundation

/// Which foot leads. Regular = left foot forward, goofy = right foot forward.
public enum Stance: String, Codable, CaseIterable, Sendable {
    case regular, goofy
}

/// Board types get different thresholds (a surfskate tilts more than a regular board; a longboard is in between).
public enum BoardType: String, Codable, CaseIterable, Sendable {
    case surfskate, regular, longboard
}

/// Where the phone is during practice.
public enum MountMode: String, Codable, CaseIterable, Sendable {
    /// Under the deck, between the trucks. Measures the board itself.
    case board
    /// In a pocket. Measures the body, so results are approximate.
    case pocket
}

/// The rider's setup, chosen during onboarding.
public struct RiderProfile: Codable, Equatable, Sendable {
    public var stance: Stance
    public var board: BoardType
    public var mount: MountMode

    public init(stance: Stance = .regular, board: BoardType = .surfskate, mount: MountMode = .pocket) {
        self.stance = stance
        self.board = board
        self.mount = mount
    }
}
