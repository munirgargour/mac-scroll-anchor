// Pure logic, no system calls.
import CoreGraphics

public struct GestureMachine {
    private enum State {
        case idle
        case pending(down: CGPoint, moved: CGVector, target: ClickTarget?)
        case holdScrolling(anchor: CGPoint)
        case awaitingTarget(down: CGPoint)
        case autoscrolling(anchor: CGPoint)
    }

    public var gain: Double = 1.0
    private let threshold: Double
    private var state = State.idle
    private var swallowNextUp = false // the middleUp matching the click that stopped autoscroll

    public init(dragThreshold: Double = 5) { threshold = dragThreshold }

    /// Engine passes middle presses outside ego/Edge only when no gesture is in flight.
    public var isIdle: Bool { if case .idle = state { return true }; return false }

    private mutating func stop(_ disposition: EventDisposition) -> (EventDisposition, [GestureOutput]) {
        state = .idle
        return (disposition, [.hideAnchor, .stopTicker])
    }

    private mutating func resolve(_ t: ClickTarget, down: CGPoint) -> [GestureOutput] {
        if t == .page {
            state = .autoscrolling(anchor: down)
            return [.showAnchor(down), .startTicker]
        }
        state = .idle
        return [.replayMiddleClick(down)]
    }

    public mutating func handle(_ input: GestureInput) -> (EventDisposition, [GestureOutput]) {
        switch (state, input) {
        case (.idle, .middleDown(let p)):
            swallowNextUp = false
            state = .pending(down: p, moved: .zero, target: nil)
            return (.swallow, [])
        case (.idle, .middleUp) where swallowNextUp:
            swallowNextUp = false
            return (.swallow, [])

        case (.pending(let down, let m, let t), .middleDragged(let dx, let dy, _)):
            let moved = CGVector(dx: m.dx + dx, dy: m.dy + dy)
            guard hypot(moved.dx, moved.dy) > threshold else {
                state = .pending(down: down, moved: moved, target: t)
                return (.swallow, [])
            }
            state = .holdScrolling(anchor: down)
            return (.swallow, [.showAnchor(down), .startTicker])
        case (.holdScrolling, .middleDragged):
            return (.swallow, [])

        case (.pending(let down, let m, _), .targetResolved(let t)):
            state = .pending(down: down, moved: m, target: t)
            return (.swallow, [])
        case (.awaitingTarget(let down), .targetResolved(let t)):
            return (.swallow, resolve(t, down: down))

        case (.pending(let down, _, let t), .middleUp):
            guard let t else { state = .awaitingTarget(down: down); return (.swallow, []) }
            return (.swallow, resolve(t, down: down))
        case (.holdScrolling, .middleUp):
            return stop(.swallow)

        case (.holdScrolling(let anchor), .tick(let cursor, let dt)),
             (.autoscrolling(let anchor), .tick(let cursor, let dt)):
            let v = SpeedCurve.velocity(offset: CGVector(dx: cursor.x - anchor.x, dy: cursor.y - anchor.y), gain: gain)
            let len = hypot(v.dx, v.dy)
            var out: [GestureOutput] = []
            if v.dx != 0 || v.dy != 0 { out.append(.scroll(ScrollDelta(dx: v.dx * dt, dy: v.dy * dt), at: cursor)) }
            out.append(.updateAnchor(direction: len > 0 ? CGVector(dx: v.dx / len, dy: v.dy / len) : .zero, cursor: cursor))
            return (.pass, out)

        case (.autoscrolling, .middleDown):
            swallowNextUp = true
            return stop(.swallow)
        case (.autoscrolling, .otherButtonDown), (.autoscrolling, .escape):
            return stop(.swallow)

        case (.autoscrolling, .wheel), (.autoscrolling, .appDeactivated),
             (.holdScrolling, .wheel), (.holdScrolling, .appDeactivated):
            return stop(.pass)
        case (.pending, .appDeactivated), (.awaitingTarget, .appDeactivated):
            state = .idle
            return (.pass, [])

        default:
            return (.pass, [])
        }
    }
}
