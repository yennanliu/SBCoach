import Foundation

/// Heel / flat / toe from the edge angle, with hysteresis and debounce so wobbles don't count.
///
/// - Hysteresis: enter an edge beyond ±`edgeEnterDeg`, go back to flat only within ±`edgeExitDeg`.
/// - Debounce: a new state counts only after it has lasted `debounceSec`; it then starts
///   from the moment it first appeared, so segment times stay accurate.
public struct EdgeStateMachine: Sendable {
    public struct Change: Equatable, Sendable {
        public let edge: BoardEdge
        /// When the new state really started (before the debounce delay).
        public let since: Double
    }

    public private(set) var edge: BoardEdge = .flat
    private var instant: BoardEdge = .flat
    private var pending: (edge: BoardEdge, since: Double)?
    private let profile: BoardProfile

    public init(profile: BoardProfile) {
        self.profile = profile
    }

    /// Feeds one edge angle. Returns the change when the confirmed state changes.
    public mutating func update(roll: Double, t: Double) -> Change? {
        instant = Self.next(instant, roll: roll, profile: profile)
        if instant == edge {
            pending = nil
            return nil
        }
        guard let pending, pending.edge == instant else {
            pending = (instant, t)
            return nil
        }
        guard t - pending.since >= profile.debounceSec else { return nil }
        edge = instant
        self.pending = nil
        return Change(edge: edge, since: pending.since)
    }

    static func next(_ state: BoardEdge, roll: Double, profile: BoardProfile) -> BoardEdge {
        switch state {
        case .flat where roll > profile.edgeEnterDeg: .toe
        case .flat where roll < -profile.edgeEnterDeg: .heel
        case .toe where roll < profile.edgeExitDeg: roll < -profile.edgeEnterDeg ? .heel : .flat
        case .heel where roll > -profile.edgeExitDeg: roll > profile.edgeEnterDeg ? .toe : .flat
        default: state
        }
    }
}
