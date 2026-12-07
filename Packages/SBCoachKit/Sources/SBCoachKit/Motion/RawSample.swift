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

    public static func encode(_ samples: [RawSample]) -> String {
        var lines = [header]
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
        try csv.split(whereSeparator: \.isNewline).enumerated().compactMap { index, line in
            if index == 0 && line.hasPrefix("t,") { return nil }
            let v = line.split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
            guard v.count == 7 else { throw DecodingError(line: index + 1) }
            return RawSample(t: v[0], gravity: Vector3(v[1], v[2], v[3]), rotationRate: Vector3(v[4], v[5], v[6]))
        }
    }
}
