// Shared types and protocols that connect the parts of the app.
import CoreGraphics

// Coordinates: global CG points, origin top-left of the main display, y grows downward.
// ScrollDelta: points the page should move. +dy = toward the end of the document, +dx = right.
public struct ScrollDelta: Equatable, Sendable {
    public var dx: Double
    public var dy: Double
    public init(dx: Double, dy: Double) { self.dx = dx; self.dy = dy }
}

public enum ClickTarget: Equatable, Sendable { case page, link, browserChrome, unknown }

public enum GestureInput: Equatable {
    case middleDown(CGPoint)
    case middleDragged(dx: Double, dy: Double, at: CGPoint) // deltas for the 5 pt hold threshold; live pointer location
    case middleUp
    case targetResolved(ClickTarget)             // async answer for the latest middleDown
    case otherButtonDown                         // left or right button down
    case escape
    case wheel                                   // real (non-synthetic) scroll wheel / trackpad event
    case appDeactivated
    case tick(cursor: CGPoint, dt: Double)       // autoscroll timer, dt in seconds
}

public enum EventDisposition: Equatable { case pass, swallow }

public enum GestureOutput: Equatable {
    case scroll(ScrollDelta, at: CGPoint)
    case replayMiddleClick(CGPoint)
    case showAnchor(CGPoint)
    case updateAnchor(direction: CGVector, cursor: CGPoint) // direction of travel (zero in dead zone); custom cursor position
    case hideAnchor
    case startTicker
    case stopTicker
}

public protocol ScrollPosting: AnyObject {
    func post(_ delta: ScrollDelta, at point: CGPoint)
    func replayMiddleClick(at point: CGPoint)
}

/// Must call `done` exactly once, on any thread, within 150 ms (return .unknown on timeout or error).
public protocol TargetClassifying: AnyObject {
    func classify(at point: CGPoint, pid: pid_t, _ done: @escaping (ClickTarget) -> Void)
}

/// Callable from any thread; implementations hop to the main thread themselves.
/// show/hide also swap the system pointer for the custom autoscroll cursor.
public protocol AnchorShowing: AnyObject {
    func show(at point: CGPoint)
    func update(direction: CGVector, cursor: CGPoint)
    func hide()
}

/// Stamped into kCGEventSourceUserData on every event we create, so the tap ignores it.
public let kSyntheticEventTag: Int64 = 0x4D53_4352
public let kSupportedBundleIDs: Set<String> = ["com.citrolabs.ego.lite", "com.microsoft.edgemac"]
