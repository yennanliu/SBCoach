import Foundation

/// One reading from the phone's motion sensors (CoreMotion `deviceMotion`), in the phone's own frame.
public struct RawSample: Codable, Equatable, Sendable {
    /// Seconds since the recording started.
    public var t: Double
    /// Gravity direction, in g (length ≈ 1).
    public var gravity: Vector3
    /// Rotation rate, in rad/s.
    public var rotationRate: Vector3
    /// Acceleration the rider gives the phone, gravity removed, in g.
    /// `nil` in recordings made before it was saved.
    public var userAcceleration: Vector3?

    public init(t: Double, gravity: Vector3, rotationRate: Vector3, userAcceleration: Vector3? = nil) {
        self.t = t
        self.gravity = gravity
        self.rotationRate = rotationRate
        self.userAcceleration = userAcceleration
    }
}

/// Raw samples as CSV, for export and for test fixtures.
public enum SampleCSV {
    public static let header = "t,gx,gy,gz,rx,ry,rz"
    /// Header when the samples carry user acceleration. Older files have the 7 columns of `header` only.
    public static let headerWithAcceleration = header + ",ax,ay,az"

    /// A recording: samples plus the calibration needed to read them.
    public struct Recording: Sendable {
        public var samples: [RawSample]
        public var calibration: Calibration?
    }

    static let calibrationPrefix = "# calibration "

    /// Encodes samples; with a calibration, adds a `# calibration lx,ly,lz,ax,ay,az` first line
    /// so the file can be analyzed later on its own.
    public static func encode(_ samples: [RawSample], calibration: Calibration? = nil) -> String {
        var lines: [String] = []
        if let c = calibration {
            let values = [c.level.x, c.level.y, c.level.z, c.rollAxis.x, c.rollAxis.y, c.rollAxis.z]
            lines.append(calibrationPrefix + values.map { String(format: "%.6f", $0) }.joined(separator: ","))
        }
        let withAcceleration = samples.contains { $0.userAcceleration != nil }
        lines.append(withAcceleration ? headerWithAcceleration : header)
        lines.reserveCapacity(samples.count + 1)
        for s in samples {
            var values = [s.t, s.gravity.x, s.gravity.y, s.gravity.z, s.rotationRate.x, s.rotationRate.y, s.rotationRate.z]
            if withAcceleration {
                let a = s.userAcceleration ?? .zero
                values += [a.x, a.y, a.z]
            }
            lines.append(values.map { String(format: "%.5f", $0) }.joined(separator: ","))
        }
        return lines.joined(separator: "\n") + "\n"
    }

    public struct DecodingError: Error, Equatable {
        public let line: Int
    }

    public static func decode(_ csv: String) throws -> [RawSample] {
        try decodeRecording(csv).samples
    }

    public static func decodeRecording(_ csv: String) throws -> Recording {
        var calibration: Calibration?
        let samples: [RawSample] = try csv.split(whereSeparator: \.isNewline).enumerated().compactMap { index, line in
            if line.hasPrefix(calibrationPrefix) {
                let v = line.dropFirst(calibrationPrefix.count).split(separator: ",").compactMap { Double($0) }
                guard v.count == 6 else { throw DecodingError(line: index + 1) }
                calibration = Calibration(level: Vector3(v[0], v[1], v[2]), rollAxis: Vector3(v[3], v[4], v[5]))
                return nil
            }
            if line.hasPrefix("t,") { return nil }
            let v = line.split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
            guard v.count == 7 || v.count == 10 else { throw DecodingError(line: index + 1) }
            return RawSample(t: v[0], gravity: Vector3(v[1], v[2], v[3]), rotationRate: Vector3(v[4], v[5], v[6]),
                             userAcceleration: v.count == 10 ? Vector3(v[7], v[8], v[9]) : nil)
        }
        return Recording(samples: samples, calibration: calibration)
    }
}

/// Did the recording keep up? iOS stops motion updates while SBCoach is suspended (screen locked without
/// background audio, a phone call), which leaves a hole in the samples, or none at all.
public enum RecordingCheck {
    /// A hole longer than this means the recording stopped for a while.
    public static let maxGapSec = 1.0
    /// Fewer samples than this share of what the rate promises means updates were lost.
    public static let minCoverage = 0.5

    /// True when `samples`, recorded at `rateHz` over `seconds`, are complete enough to score.
    public static func isComplete(_ samples: [RawSample], seconds: Double, rateHz: Double) -> Bool {
        guard seconds > 0 else { return true }
        // `t` counts from the first sample, so a late start shows as samples ending early.
        guard let last = samples.last, seconds - last.t <= maxGapSec + 0.5 else { return false }
        for (a, b) in zip(samples, samples.dropFirst()) where b.t - a.t > maxGapSec { return false }
        return Double(samples.count) >= seconds * rateHz * minCoverage
    }
}
