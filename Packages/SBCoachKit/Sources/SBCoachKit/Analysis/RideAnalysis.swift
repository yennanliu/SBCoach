import Foundation

/// A stretch of the ride spent on one edge (or flat).
public struct EdgeSegment: Equatable, Sendable {
    public let edge: BoardEdge
    public let start: Double
    public let end: Double
    /// Largest edge angle in the segment, signed (+ toe, − heel).
    public let peakRoll: Double
    /// How much the heading changed during the segment, in degrees (signed).
    public let headingChange: Double

    public var duration: Double { end - start }
}

/// Switching from one edge to the other, through a short flat moment (or directly).
public struct EdgeChange: Equatable, Sendable {
    public let from: BoardEdge
    public let to: BoardEdge
    /// When the new edge started.
    public let time: Double
    /// Time spent flat in between.
    public let transitionSec: Double
    /// Transition within the profile's min…max window.
    public let isSmooth: Bool
}

/// A turn: an edge segment that changed heading enough.
public struct Turn: Equatable, Sendable {
    public let segment: EdgeSegment
    public var edge: BoardEdge { segment.edge }
    public var headingChange: Double { abs(segment.headingChange) }
    public var peakAngle: Double { abs(segment.peakRoll) }
}

/// Everything the drills are scored from, computed once per ride.
public struct RideAnalysis: Sendable {
    /// A flat gap longer than this splits two edges into separate moves instead of an edge change.
    public static let maxFlatGapSec = 1.5

    public let samples: [BoardSample]
    public let profile: BoardProfile
    public let segments: [EdgeSegment]
    public let edgeChanges: [EdgeChange]
    /// Pushes and foot-downs, or `nil` when they can't be known: no acceleration in the recording,
    /// or the phone in a pocket (it then moves with the body, not the board).
    public let pushes: [PushEvent]?

    public init(samples: [BoardSample], profile: BoardProfile, pushes: [PushEvent]? = nil) {
        self.samples = samples
        self.profile = profile
        self.segments = Self.segments(samples, profile: profile)
        self.edgeChanges = Self.edgeChanges(segments, samples: samples, profile: profile)
        self.pushes = pushes
    }

    /// Analyses a raw recording: board samples, and pushes when the phone is on the board.
    public init(raw: [RawSample], calibration: Calibration, profile: BoardProfile, mount: MountMode) {
        self.init(samples: MotionProcessor.process(raw, calibration: calibration), profile: profile,
                  pushes: mount == .board ? PushDetector.events(raw, calibration: calibration, profile: profile) : nil)
    }

    public var duration: Double { (samples.last?.t ?? 0) - (samples.first?.t ?? 0) }

    /// Edge segments (not flat) whose heading changed by at least `minHeading`.
    public func turns(minHeading: Double) -> [Turn] {
        segments.filter { $0.edge != .flat && abs($0.headingChange) >= minHeading }.map(Turn.init)
    }

    public func edgeSegments(_ edge: BoardEdge) -> [EdgeSegment] {
        segments.filter { $0.edge == edge }
    }

    // MARK: - Building blocks

    static func segments(_ samples: [BoardSample], profile: BoardProfile) -> [EdgeSegment] {
        guard let first = samples.first else { return [] }
        var machine = EdgeStateMachine(profile: profile)
        var boundaries: [(edge: BoardEdge, start: Double)] = [(.flat, first.t)]
        for sample in samples {
            if let change = machine.update(roll: sample.roll, t: sample.t) {
                boundaries.append((change.edge, change.since))
            }
        }

        return boundaries.indices.compactMap { i in
            let start = boundaries[i].start
            let end = i + 1 < boundaries.count ? boundaries[i + 1].start : samples.last!.t
            let inside = samples.filter { $0.t >= start && $0.t < end }
            guard let firstInside = inside.first, let lastInside = inside.last else { return nil }
            let peak = inside.max { abs($0.roll) < abs($1.roll) }!.roll
            return EdgeSegment(edge: boundaries[i].edge, start: start, end: end,
                               peakRoll: peak, headingChange: lastInside.heading - firstInside.heading)
        }
    }

    /// Transition time = from the last moment fully on the old edge (beyond `edgeEnterDeg`)
    /// to the moment the new edge starts: the time spent rolling between the two edges.
    static func edgeChanges(_ segments: [EdgeSegment], samples: [BoardSample], profile: BoardProfile) -> [EdgeChange] {
        var changes: [EdgeChange] = []
        var lastEdge: EdgeSegment?
        var flatTime = 0.0
        for segment in segments {
            if segment.edge == .flat {
                flatTime += segment.duration
                continue
            }
            if let previous = lastEdge, previous.edge != segment.edge, flatTime <= maxFlatGapSec {
                let oldSign: Double = previous.edge == .toe ? 1 : -1
                let leftOldEdge = samples.last { $0.t < segment.start && $0.roll * oldSign >= profile.edgeEnterDeg }?.t
                let transition = segment.start - (leftOldEdge ?? previous.end)
                let smooth = (profile.edgeChangeMinSec...profile.edgeChangeMaxSec).contains(transition)
                changes.append(EdgeChange(from: previous.edge, to: segment.edge, time: segment.start,
                                          transitionSec: transition, isSmooth: smooth))
            }
            lastEdge = segment
            flatTime = 0
        }
        return changes
    }
}
