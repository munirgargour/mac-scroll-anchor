import CoreGraphics
import Foundation
import MiddleScrollKit

// poster scroll <dy> [dx] | poster click. Waits 3 s so you can hover a browser, then acts at the mouse location.
func debugPoster(_ args: [String]) {
    let poster = ScrollPoster()
    print("posting in 3 s: hover the browser page"); Thread.sleep(forTimeInterval: 3)
    let at = CGEvent(source: nil)?.location ?? .zero
    switch args.first {
    case "scroll":
        let dy = args.count > 1 ? Double(args[1]) ?? 0 : 0, dx = args.count > 2 ? Double(args[2]) ?? 0 : 0
        let n = 60   // 0.5 s at 120 Hz
        for _ in 0..<n {
            poster.post(ScrollDelta(dx: dx / Double(n), dy: dy / Double(n)), at: at)
            Thread.sleep(forTimeInterval: 0.5 / Double(n))
        }
        print("scrolled dy=\(dy) dx=\(dx) at \(at)")
    case "click":
        poster.replayMiddleClick(at: at); print("middle click at \(at)")
    default: print("usage: msdebug poster scroll <dy> [dx] | poster click")
    }
}
