import CoreGraphics
import Foundation
import MiddleScrollKit

func runSpeedCurveChecks() {
    func v(_ x: Double, _ y: Double, _ g: Double = 1) -> CGVector {
        SpeedCurve.velocity(offset: CGVector(dx: x, dy: y), gain: g)
    }
    check(v(12, 0) == .zero && v(0, -12) == .zero && v(5, 11) == .zero, "dead zone is zero on both axes")
    check(v(-60, -80).dx == -v(60, 80).dx && v(-60, -80).dy == -v(60, 80).dy, "sign symmetry")
    check(v(0, 50).dy > 0 && v(0, -50).dy < 0, "pointer below scrolls down")
    var prev = 0.0
    for d in stride(from: 13.0, through: 300, by: 1) {
        let s = v(0, d).dy
        check(s > prev, "strictly increasing at \(d)")
        prev = s
    }
    check(abs(v(0, 112).dy - 600) < 1, "100 pt past dead zone is about 600 at gain 1")
    check(v(0, 5000).dy == 6000 && v(-5000, 0).dx == -6000, "cap")
    check(abs(v(0, 62, 2).dy - 2 * v(0, 62).dy) < 1e-9, "gain scales linearly")
    check(v(80, 0).dy == 0 && v(0, 80).dx == 0, "axes independent")
    check(v(80, 30).dx == v(80, 0).dx && v(80, 30).dy == v(0, 30).dy, "axes computed separately")

    var ticks = 0, minDt = Double.infinity, maxDt = 0.0
    let t = AutoscrollTicker(hz: 100) { dt in ticks += 1; minDt = min(minDt, dt); maxDt = max(maxDt, dt) }
    t.start(); t.start()  // second start must not add a timer
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.2))
    check((15...22).contains(ticks), "ticker fired \(ticks) times in 0.2s at 100 Hz (about 20)")
    check(minDt > 0 && maxDt <= 0.05, "dt in (0, 0.05]")
    t.stop()
    let after = ticks
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
    check(ticks == after, "stop() halts ticks")
}
