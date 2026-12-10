import CoreGraphics
import Foundation

// Wheel units are "content moves": positive wheel1 = page moves down = scrolls toward the START.
// ScrollDelta +dy means toward the END, so flip. UNVERIFIED: whether natural scrolling inverts synthetic events too.
private let kWheelSign = -1.0

// Phase recipe: no scrollPhase/momentumPhase fields, continuous pixel deltas (what a plain smooth-scroll mouse sends).
// Chromium treats precise deltas without phases as direct wheel input and does not animate on top. UNVERIFIED.
// Alternative if it stutters: began(1) on the first post after a gap, changed(2) after, ended(4) on idle (Mac Mouse Fix style).
public final class ScrollPoster: ScrollPosting {
    private var remX = 0.0, remY = 0.0   // sub-pixel remainders carried between calls
    private let lock = NSLock()

    public init() {}

    public func post(_ delta: ScrollDelta, at point: CGPoint) {
        lock.lock(); defer { lock.unlock() }
        let x = remX + delta.dx * kWheelSign, y = remY + delta.dy * kWheelSign
        let ix = x.rounded(.towardZero), iy = y.rounded(.towardZero)
        remX = x - ix; remY = y - iy
        guard ix != 0 || iy != 0 else { return }
        guard let e = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2,
                              wheel1: Int32(iy), wheel2: Int32(ix), wheel3: 0) else { return }
        // Must be the live pointer: posting at the HID tap warps the pointer to the event's location, and the
        // default location is stale during a held drag. shortcut: scrolls what is under the pointer, not the anchor.
        e.location = point
        e.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        e.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: Int64(iy))
        e.setIntegerValueField(.scrollWheelEventPointDeltaAxis2, value: Int64(ix))
        e.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: iy)
        e.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: ix)
        e.setIntegerValueField(.eventSourceUserData, value: kSyntheticEventTag)
        e.post(tap: .cghidEventTap)
    }

    public func replayMiddleClick(at point: CGPoint) {
        for type in [CGEventType.otherMouseDown, .otherMouseUp] {
            guard let e = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: .center) else { continue }
            e.setIntegerValueField(.eventSourceUserData, value: kSyntheticEventTag)
            e.post(tap: .cghidEventTap)
        }
    }
}
