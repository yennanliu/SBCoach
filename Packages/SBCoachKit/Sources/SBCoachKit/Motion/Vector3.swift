import Foundation

/// A small 3D vector, enough for gravity and rotation-rate math.
public struct Vector3: Codable, Equatable, Sendable {
    public var x, y, z: Double

    public init(_ x: Double, _ y: Double, _ z: Double) {
        self.x = x
        self.y = y
        self.z = z
    }

    public static let zero = Vector3(0, 0, 0)

    public var length: Double { (x * x + y * y + z * z).squareRoot() }
    public var normalized: Vector3 { let l = length; return l > 0 ? self / l : .zero }

    public func dot(_ o: Vector3) -> Double { x * o.x + y * o.y + z * o.z }
    public func cross(_ o: Vector3) -> Vector3 {
        Vector3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x)
    }

    /// Angle to another vector, in degrees.
    public func angle(to o: Vector3) -> Double {
        atan2(cross(o).length, dot(o)) * 180 / .pi
    }

    /// Rotates around a unit `axis` by `degrees` (right-hand rule, Rodrigues' formula).
    public func rotated(around axis: Vector3, degrees: Double) -> Vector3 {
        let t = degrees * .pi / 180
        return self * cos(t) + axis.cross(self) * sin(t) + axis * (axis.dot(self) * (1 - cos(t)))
    }

    public static func + (a: Vector3, b: Vector3) -> Vector3 { Vector3(a.x + b.x, a.y + b.y, a.z + b.z) }
    public static func - (a: Vector3, b: Vector3) -> Vector3 { Vector3(a.x - b.x, a.y - b.y, a.z - b.z) }
    public static func * (a: Vector3, s: Double) -> Vector3 { Vector3(a.x * s, a.y * s, a.z * s) }
    public static func / (a: Vector3, s: Double) -> Vector3 { Vector3(a.x / s, a.y / s, a.z / s) }

    public static func mean(_ vectors: [Vector3]) -> Vector3 {
        guard !vectors.isEmpty else { return .zero }
        return vectors.reduce(.zero, +) / Double(vectors.count)
    }
}
