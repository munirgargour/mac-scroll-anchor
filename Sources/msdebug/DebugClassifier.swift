import CoreGraphics
import Foundation
import MiddleScrollKit

/// classify <x> <y> <pid>: prints role chain, result, and lookup time. Needs Accessibility permission.
func debugClassifier(_ args: [String]) {
    guard args.count == 3, let x = Double(args[0]), let y = Double(args[1]), let pid = Int32(args[2]) else {
        print("usage: msdebug classify <x> <y> <pid>"); return
    }
    let t0 = Date()
    let roles = TargetClassifier().roleChain(at: CGPoint(x: x, y: y), pid: pid)
    let ms = Date().timeIntervalSince(t0) * 1000
    print("roles: \(roles.joined(separator: " > "))")
    print("result: \(TargetClassifier.classify(roles: roles))  time: \(String(format: "%.1f", ms)) ms")
}
