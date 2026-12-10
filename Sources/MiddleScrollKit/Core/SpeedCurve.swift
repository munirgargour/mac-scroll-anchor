// Pure logic.
import CoreGraphics
import Foundation

public enum SpeedCurve {
    static let deadZone = 12.0
    static let cap = 6000.0
    // 100 pt past the dead zone gives 600 pt/s at gain 1.
    static let k = 600.0 / pow(100.0, 1.6)

    /// offset = cursor - anchor (CG points). Returns velocity in points/second per axis.
    public static func velocity(offset: CGVector, gain: Double) -> CGVector {
        CGVector(dx: axis(Double(offset.dx), gain), dy: axis(Double(offset.dy), gain))
    }

    private static func axis(_ d: Double, _ gain: Double) -> Double {
        let v = gain * k * pow(max(0, abs(d) - deadZone), 1.6)
        return d < 0 ? -min(v, cap) : min(v, cap)
    }
}
