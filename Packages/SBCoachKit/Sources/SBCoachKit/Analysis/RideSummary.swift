import Foundation

extension DrillSpec {
    /// How long a practice run records at most. The app stops earlier once the drill is passed.
    public var recordingSeconds: Double {
        switch kind {
        case .steady, .stance: (seconds ?? 5) + 10
        case .edgeHold, .cTurn, .pivot: 20
        case .sTurn where (reps ?? 4) > 6: 60  // long chains (B11) need more time
        case .rocking, .edgeChange, .sTurn, .figure8: 45
        case .ticTac: 30
        case .radiusLadder: 60
        }
    }
}

/// A top-down sketch of the ride: heading integrated at a constant speed.
/// Absolute position drifts, but the turn shape (the S-curve) is what matters.
public enum HeadingPath {
    public struct Point: Equatable, Sendable {
        public let t: Double
        public let x: Double
        public let y: Double
    }

    /// One point per `step` samples, starting at the origin heading "up".
    public static func points(_ samples: [BoardSample], speed: Double = 1, step: Int = 5) -> [Point] {
        guard let first = samples.first else { return [] }
        var x = 0.0, y = 0.0, lastT = first.t
        var points = [Point(t: first.t, x: 0, y: 0)]
        for (i, s) in samples.enumerated().dropFirst() {
            let dt = s.t - lastT
            lastT = s.t
            let radians = s.heading * .pi / 180
            x += sin(radians) * speed * dt
            y += cos(radians) * speed * dt
            if i % step == 0 { points.append(Point(t: s.t, x: x, y: y)) }
        }
        return points
    }
}

extension Array {
    /// Every `step`-th element, for charts.
    public func every(_ step: Int) -> [Element] {
        guard step > 1 else { return self }
        return enumerated().compactMap { $0.offset % step == 0 ? $0.element : nil }
    }
}
