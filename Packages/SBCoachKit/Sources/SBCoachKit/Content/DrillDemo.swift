import Foundation

/// A short looping animation of what a drill looks like, for the lesson and practice screens.
///
/// Each drill is scripted as speed, turn rate and edge angle over time; the path is integrated from them,
/// so the board always leans into the way it turns. Drawn for a regular rider: the toe edge is on the right
/// seen from behind, so a toe-edge turn (positive roll) goes right. Mirror it for goofy.
/// Positions are scaled to fit −1…1 with the aspect ratio kept.
public struct DrillDemo: Sendable {
    public struct Frame: Hashable, Sendable {
        /// Time into the loop, in seconds.
        public let t: Double
        /// Position seen from above, in −1…1: x to the right, y in the riding direction at the start.
        public let x: Double
        public let y: Double
        /// Direction of travel in degrees, 0 = straight ahead at the start, positive = right (toe side).
        public let heading: Double
        /// Edge angle in degrees: positive = toe edge, negative = heel edge.
        public let roll: Double
    }

    public let kind: DrillSpec.Kind
    /// Length of one loop, in seconds.
    public let duration: Double
    public let frames: [Frame]

    /// Frames per second of `frames`.
    public static let rate = 60.0

    /// The frame at a time, looping.
    public func frame(at time: Double) -> Frame {
        let phase = time.truncatingRemainder(dividingBy: duration)
        let index = Int((phase < 0 ? phase + duration : phase) * Self.rate)
        return frames[min(max(index, 0), frames.count - 1)]
    }

    /// True if the board stays in place (the drill is about tilting or pivoting, not riding).
    public var staysInPlace: Bool {
        let xs = frames.map(\.x), ys = frames.map(\.y)
        return (xs.max()! - xs.min()!) < 1e-9 && (ys.max()! - ys.min()!) < 1e-9
    }

    public init(kind: DrillSpec.Kind) {
        let script = Self.script(kind)
        self.kind = kind
        self.duration = script.duration

        var raw: [(t: Double, x: Double, y: Double, heading: Double, roll: Double)] = []
        var x = 0.0, y = 0.0, heading = 0.0
        let dt = 1 / Self.rate
        let count = Int((script.duration * Self.rate).rounded())
        for i in 0..<count {
            let t = Double(i) * dt
            let (speed, yawRate, roll) = script.motion(t)
            raw.append((t, x, y, heading, roll))
            let radians = heading * .pi / 180
            x += speed * sin(radians) * dt
            y += speed * cos(radians) * dt
            heading += yawRate * dt
        }

        // Fit into −1…1, centred, keeping the aspect ratio.
        let xs = raw.map(\.x), ys = raw.map(\.y)
        let midX = (xs.max()! + xs.min()!) / 2, midY = (ys.max()! + ys.min()!) / 2
        let half = max(xs.max()! - xs.min()!, ys.max()! - ys.min()!) / 2
        let scale = half > 1e-9 ? 1 / half : 0
        frames = raw.map {
            Frame(t: $0.t, x: ($0.x - midX) * scale, y: ($0.y - midY) * scale, heading: $0.heading, roll: $0.roll)
        }
    }

    // MARK: - Scripts

    private struct Script {
        let duration: Double
        /// Speed (any unit), turn rate (°/s, positive = right) and edge angle (°) at time t.
        let motion: (Double) -> (speed: Double, yawRate: Double, roll: Double)
    }

    /// Edge angle that turns at `yawRate`; a demo lean, not a measured one.
    private static func lean(_ yawRate: Double) -> Double { yawRate / 6 }

    /// 0 → 1 → 0 over `length` seconds, flat at 1 in the middle, smooth at both ends.
    private static func plateau(_ t: Double, _ length: Double, ramp: Double) -> Double {
        guard t > 0, t < length else { return 0 }
        let up = min(t / ramp, 1), down = min((length - t) / ramp, 1)
        let s = min(up, down)
        return s * s * (3 - 2 * s)
    }

    // Turn rates use cos, not sin, so the heading swings evenly either side of straight ahead.

    private static func script(_ kind: DrillSpec.Kind) -> Script {
        switch kind {
        case .steady:
            // Roll straight with the board level.
            return Script(duration: 3) { _ in (1, 0, 0) }

        case .edgeHold:
            // Toe edge, back to flat, heel edge: a gentle drift each way.
            return Script(duration: 6) { t in
                let toe = plateau(t, 3, ramp: 0.6), heel = plateau(t - 3, 3, ramp: 0.6)
                let yaw = 20 * (toe - heel)
                return (1, yaw, 12 * (toe - heel))
            }

        case .rocking:
            // Standing still, rocking heel ↔ toe.
            return Script(duration: 3) { t in (0, 0, 12 * sin(2 * .pi * t / 1.5)) }

        case .edgeChange:
            // Quick switches between edges while rolling: short, sharp wiggles.
            return Script(duration: 4) { t in
                let side = tanh(4 * cos(2 * .pi * t / 2))
                return (1, 30 * side, 10 * side)
            }

        case .cTurn:
            // Straight in, one long turn on the toe edge (about 150°), straight out.
            return Script(duration: 5) { t in
                let yaw = 50 * plateau(t - 0.8, 3.4, ramp: 0.5)
                return (1, yaw, lean(yaw))
            }

        case .sTurn:
            // Linked turns with an even rhythm.
            return Script(duration: 4) { t in
                let yaw = 90 * cos(2 * .pi * t / 4)
                return (1, yaw, lean(yaw))
            }

        case .pivot:
            // Roll in, kick the nose round 90°, roll out.
            return Script(duration: 4) { t in
                let spin = plateau(t - 1.5, 0.8, ramp: 0.3)
                let speed = 1 - spin
                return (speed, 180 * spin, 0)
            }

        case .radiusLadder:
            // Three sets of turns, each shorter and tighter than the one before.
            return Script(duration: 9) { t in
                let set = min(Int(t / 3), 2)
                let period = [3.0, 2.0, 1.5][set]
                let amplitude = [45.0, 70.0, 95.0][set]
                let local = t - Double(set) * 3
                let yaw = amplitude * cos(2 * .pi * local / period)
                return (1, yaw, lean(yaw))
            }

        case .figure8:
            // A full loop on the toe edge, then a full loop on the heel edge.
            return Script(duration: 8) { t in
                let yaw: Double = t < 4 ? 90 : -90
                return (1, yaw, lean(yaw))
            }

        case .ticTac:
            // Short quick nose swings, pivoting on the back wheels, moving slowly forward.
            return Script(duration: 3) { t in
                let yaw = 150 * cos(2 * .pi * t / 0.75)
                return (0.4, yaw, 0)
            }
        }
    }
}
