import CoreGraphics
import MiddleScrollKit

func runGestureChecks() {
    let p = CGPoint(x: 100, y: 200)
    func run(_ m: inout GestureMachine, _ i: GestureInput, _ d: EventDisposition, _ o: [GestureOutput], _ why: String) {
        let r = m.handle(i)
        check(r.0 == d && r.1 == o, "\(why): got \(r)")
    }
    func pending() -> GestureMachine { var m = GestureMachine(); _ = m.handle(.middleDown(p)); return m }
    func hold() -> GestureMachine { var m = pending(); _ = m.handle(.middleDragged(dx: 6, dy: 0, at: .zero)); return m }
    func auto() -> GestureMachine { var m = pending(); _ = m.handle(.targetResolved(.page)); _ = m.handle(.middleUp); return m }
    // escape passes only in idle, so this proves the machine returned to idle
    func isIdle(_ m: inout GestureMachine, _ why: String) { run(&m, .escape, .pass, [], "\(why) -> idle") }
    let stop: [GestureOutput] = [.hideAnchor, .stopTicker]
    let start: [GestureOutput] = [.showAnchor(p), .startTicker]

    // idle: nothing of the user's is eaten
    var m = GestureMachine()
    run(&m, .middleDown(p), .swallow, [], "idle middleDown")
    let passes: [(GestureInput, String)] = [(.escape, "escape"), (.otherButtonDown, "otherButtonDown"), (.wheel, "wheel"),
        (.middleUp, "middleUp"), (.appDeactivated, "appDeactivated"),
        (.tick(cursor: p, dt: 0.016), "tick"), (.targetResolved(.page), "targetResolved")]
    for (i, n) in passes {
        var idle = GestureMachine()
        run(&idle, i, .pass, [], "idle \(n) passes")
    }

    // pending: threshold and accumulation
    m = pending()
    run(&m, .middleDragged(dx: 3, dy: 0, at: .zero), .swallow, [], "pending drag under threshold")
    run(&m, .middleDragged(dx: 0, dy: 5, at: .zero), .swallow, start, "pending drag accumulates past threshold -> hold")
    run(&m, .middleDragged(dx: 50, dy: 50, at: .zero), .swallow, [], "hold drag swallowed")
    m = pending()
    run(&m, .middleDragged(dx: 5, dy: 0, at: .zero), .swallow, [], "exactly threshold is not past it")

    // target resolution
    m = pending()
    run(&m, .targetResolved(.page), .swallow, [], "pending stores target")
    run(&m, .middleUp, .swallow, start, "pending + page + up -> autoscroll")
    for t in [ClickTarget.link, .browserChrome, .unknown] {
        m = pending(); _ = m.handle(.targetResolved(t))
        run(&m, .middleUp, .swallow, [.replayMiddleClick(p)], "pending + \(t) + up -> replay")
        isIdle(&m, "replay")
    }
    m = pending()
    run(&m, .middleUp, .swallow, [], "pending + nil + up -> awaitingTarget")
    run(&m, .targetResolved(.page), .swallow, start, "awaiting + page -> autoscroll")
    m = pending(); _ = m.handle(.middleUp)
    run(&m, .targetResolved(.link), .swallow, [.replayMiddleClick(p)], "awaiting + link -> replay")
    m = hold()
    run(&m, .targetResolved(.page), .pass, [], "stale targetResolved in hold ignored")
    m = auto()
    run(&m, .targetResolved(.link), .pass, [], "stale targetResolved in autoscroll ignored")

    // hold release
    m = hold()
    run(&m, .middleUp, .swallow, stop, "hold + up stops")
    isIdle(&m, "hold up")

    // tick: SpeedCurve may be a stub returning zero, so expectations derive from it
    for (n, mk) in [("hold", hold), ("autoscroll", auto)] {
        var t = mk()
        let c = CGPoint(x: 100, y: 300)
        let r = t.handle(.tick(cursor: c, dt: 0.016))
        let v = SpeedCurve.velocity(offset: CGVector(dx: 0, dy: 100), gain: t.gain)
        let upd = GestureOutput.updateAnchor(direction: v == .zero ? .zero : CGVector(dx: 0, dy: v.dy / abs(v.dy)), cursor: c)
        let expect: [GestureOutput] = v == .zero ? [upd] : [.scroll(ScrollDelta(dx: 0, dy: v.dy * 0.016), at: c), upd]
        check(r.0 == .pass && r.1 == expect, "\(n) tick: got \(r)")
    }

    // autoscroll stops
    m = auto()
    run(&m, .middleDown(CGPoint(x: 1, y: 1)), .swallow, stop, "auto + middleDown stops")
    run(&m, .middleUp, .swallow, [], "matching middleUp swallowed")
    run(&m, .middleUp, .pass, [], "only one middleUp swallowed")
    for (i, n) in [(GestureInput.otherButtonDown, "otherButtonDown"), (.escape, "escape")] {
        m = auto(); run(&m, i, .swallow, stop, "auto + \(n) stops, swallowed")
        isIdle(&m, n)
    }
    for (i, n) in [(GestureInput.wheel, "wheel"), (.appDeactivated, "appDeactivated")] {
        m = auto(); run(&m, i, .pass, stop, "auto + \(n) stops, passes")
        m = hold(); run(&m, i, .pass, stop, "hold + \(n) stops, passes")
    }
    m = pending(); run(&m, .appDeactivated, .pass, [], "pending + appDeactivated resets")
    run(&m, .middleDown(p), .swallow, [], "pending reset -> idle accepts middleDown")
    m = pending(); _ = m.handle(.middleUp); run(&m, .appDeactivated, .pass, [], "awaiting + appDeactivated resets")
    run(&m, .targetResolved(.page), .pass, [], "awaiting reset -> late target ignored")
    m = hold(); run(&m, .escape, .pass, [], "hold + escape passes (only autoscroll handles it)")
}

func runIsIdleChecks() {
    var m = GestureMachine()
    check(m.isIdle, "isIdle at start")
    _ = m.handle(.middleDown(.zero))
    check(!m.isIdle, "not idle while pending")
    _ = m.handle(.targetResolved(.link)); _ = m.handle(.middleUp)
    check(m.isIdle, "idle after replayed link click")
}
