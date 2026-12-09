import Foundation

/// A push or a foot down: a burst of acceleration along the board while it is flat.
public struct PushEvent: Equatable, Sendable {
    /// When the burst started.
    public let start: Double
    public let end: Double
    /// Strongest acceleration along the board in the burst, in g.
    public let peakG: Double
}

/// **Experimental** (S-turn plan, risk R2): finds pushes and foot-downs in a recording,
/// to check whether "S-turn, no foot down" (B6+, lesson B11) can be measured.
///
/// Pushing off the ground, or putting a foot down to brake, speeds the board up or slows it down
/// along its length, mostly while it rides flat. Carving pushes the phone sideways instead (the turn's pull),
/// so only the acceleration **along the board** counts, and only while the board is flat.
/// Wheel vibration is much faster than a push and is filtered out.
///
/// Used by B11 (S-turn, no foot down) to break a chain of linked turns. The thresholds passed a dry run
/// on simulated rides; re-check them on real recordings labelled "pushes" and "no pushes"
/// (`sbcoach-analyze --pushes`). Board mount only:
/// in a pocket the phone moves with the rider's body, not with the board.
public enum PushDetector {
    /// Acceleration along the board, after filtering, that starts a push.
    public static let thresholdG = 0.15
    /// A push ends when the acceleration drops below this share of the threshold.
    public static let releaseRatio = 0.5
    /// Pushes come at 1–2 per second; vibration from the wheels is 10 Hz and up.
    public static let cutoffHz = 3.0
    /// Two bursts closer than this are one push (the foot touching down, then pushing off).
    public static let mergeGapSec = 0.4
    /// A push is a stroke of the leg, a fifth of a second (0.2 s) or more. Shorter jolts are cracks and pebbles under the wheels.
    public static let minDurationSec = 0.2

    /// Pushes in the recording, or `nil` when it has no acceleration (recorded before it was saved).
    public static func events(_ samples: [RawSample], calibration: Calibration, profile: BoardProfile) -> [PushEvent]? {
        guard samples.contains(where: { $0.userAcceleration != nil }) else { return nil }
        var filter = LowPassFilter(cutoffHz: cutoffHz)
        var rollFilter = LowPassFilter(cutoffHz: MotionProcessor.cutoffHz)
        var lastT: Double?
        var events: [PushEvent] = []
        var open: (start: Double, peak: Double)?

        func close(at t: Double) {
            guard let burst = open else { return }
            open = nil
            if let last = events.last, burst.start - last.end < mergeGapSec {
                events[events.count - 1] = PushEvent(start: last.start, end: t, peakG: max(last.peakG, burst.peak))
            } else {
                events.append(PushEvent(start: burst.start, end: t, peakG: burst.peak))
            }
        }

        for sample in samples {
            let dt = lastT.map { min(max(sample.t - $0, 0), 0.1) } ?? 0
            lastT = sample.t
            // No time has passed on the first sample, so the filter would pass it through unfiltered
            // and a vibration spike there would look like a push: start from rest instead.
            let raw = dt > 0 ? (sample.userAcceleration ?? .zero).dot(calibration.rollAxis) : 0
            let along = abs(filter(raw, dt: dt))
            let roll = rollFilter(calibration.roll(gravity: sample.gravity), dt: dt)
            let flat = abs(roll) < profile.edgeEnterDeg

            if var burst = open {
                if along < thresholdG * releaseRatio || !flat {
                    close(at: sample.t)
                } else {
                    burst.peak = max(burst.peak, along)
                    open = burst
                }
            } else if flat && along >= thresholdG {
                open = (sample.t, along)
            }
        }
        if let t = samples.last?.t { close(at: t) }
        return events.filter { $0.end - $0.start >= minDurationSec }
    }
}
