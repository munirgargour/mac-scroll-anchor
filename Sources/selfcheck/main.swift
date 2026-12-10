// Test runner (XCTest needs Xcode, so checks run as: swift run selfcheck). A failed check exits non-zero.
import Foundation
import MiddleScrollKit

var failures = 0
func check(_ ok: @autoclosure () -> Bool, _ msg: String, file: String = #fileID, line: Int = #line) {
    if !ok() { failures += 1; print("FAIL \(file):\(line) \(msg)") }
}

check(ScrollDelta(dx: 1, dy: 2).dy == 2, "contracts")
runGestureChecks()
runIsIdleChecks()
runClassifierChecks()
runSpeedCurveChecks()

print(failures == 0 ? "selfcheck: all passed" : "selfcheck: \(failures) failed")
exit(failures == 0 ? 0 : 1)
