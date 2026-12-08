import Foundation

/// Detection thresholds for one board type and mount mode. Tuned in `BoardProfiles.json`, not in code.
public struct BoardProfile: Codable, Equatable, Sendable {
    /// Roll beyond ±this enters an edge.
    public var edgeEnterDeg: Double
    /// Roll within ±this returns to flat (hysteresis: smaller than `edgeEnterDeg`).
    public var edgeExitDeg: Double
    /// Peak edge angle a good turn reaches.
    public var targetPeakDeg: Double
    /// A smooth edge change spends this long (min…max) passing through flat.
    public var edgeChangeMinSec: Double
    public var edgeChangeMaxSec: Double
    /// Heading change that makes a complete C-turn.
    public var cTurnMinHeadingDeg: Double
    /// Heading change for each turn in an S-turn (linked turns are shallower).
    public var sTurnMinHeadingDeg: Double
    /// A state must last this long to count (ignores wobbles).
    public var debounceSec: Double
}

/// The bundled threshold sets: one per board type, plus a pocket-mode adjustment.
public struct BoardProfiles: Codable, Sendable {
    public struct PocketAdjustment: Codable, Sendable {
        /// Body lean is smaller than board tilt, so angle thresholds are scaled down.
        public var angleMultiplier: Double
        public var debounceSec: Double
    }

    public var surfskate: BoardProfile
    public var regular: BoardProfile
    public var longboard: BoardProfile
    public var pocket: PocketAdjustment

    public static let bundled: BoardProfiles = {
        guard let url = Bundle.module.url(forResource: "BoardProfiles", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let profiles = try? JSONDecoder().decode(BoardProfiles.self, from: data)
        else { fatalError("BoardProfiles.json is missing or invalid") }
        return profiles
    }()

    public func profile(board: BoardType, mount: MountMode) -> BoardProfile {
        var profile = switch board {
        case .surfskate: surfskate
        case .regular: regular
        case .longboard: longboard
        }
        if mount == .pocket {
            let m = pocket.angleMultiplier
            profile.edgeEnterDeg *= m
            profile.edgeExitDeg *= m
            profile.targetPeakDeg *= m
            profile.debounceSec = pocket.debounceSec
        }
        return profile
    }
}
