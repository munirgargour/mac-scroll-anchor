// Live check: shows the anchor + cursor for 5 s following the real mouse. Needs the desktop.
import AppKit
import MiddleScrollKit

func debugOverlay(_ args: [String]) {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let overlay = AnchorOverlay()
    let origin = CGEvent(source: nil)?.location ?? .zero   // CG global, top-left origin
    overlay.show(at: origin)
    let start = Date()
    Timer.scheduledTimer(withTimeInterval: 1.0 / 120, repeats: true) { t in
        if Date().timeIntervalSince(start) >= 5 {
            t.invalidate()
            overlay.hide()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { exit(0) }
            return
        }
        let p = CGEvent(source: nil)?.location ?? origin
        let v = CGVector(dx: p.x - origin.x, dy: p.y - origin.y)
        overlay.update(direction: hypot(v.dx, v.dy) < 12 ? .zero : v, cursor: p)
    }
    app.run()
}
