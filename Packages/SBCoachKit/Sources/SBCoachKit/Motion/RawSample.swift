import Foundation

/// One reading from the phone's motion sensors (CoreMotion `deviceMotion`), in the phone's own frame.
public struct RawSample: Codable, Equatable, Sendable {
    /// Seconds since the recording started.
    public var t: Double
    /// Gravity direction, in g (length ≈ 1).
    public var gravity: Vector3
    /// Rotation rate, in rad/s.
    public var rotationRate: Vector3

    public init(t: Double, gravity: Vector3, rotationRate: Vector3) {
        self.t = t
        self.gravity = gravity
        self.rotationRate = rotationRate
    }
}

/// Raw samples as CSV, for export and for test fixtures.
public enum SampleCSV {
    public static let header = "t,gx,gy,gz,rx,ry,rz"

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
        lines.append(header)
        lines.reserveCapacity(samples.count + 1)
        for s in samples {
            let values = [s.t, s.gravity.x, s.gravity.y, s.gravity.z, s.rotationRate.x, s.rotationRate.y, s.rotationRate.z]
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
            guard v.count == 7 else { throw DecodingError(line: index + 1) }
            return RawSample(t: v[0], gravity: Vector3(v[1], v[2], v[3]), rotationRate: Vector3(v[4], v[5], v[6]))
        }
        return Recording(samples: samples, calibration: calibration)
    }
}
