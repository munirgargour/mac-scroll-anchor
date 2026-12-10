// Glues the event tap to the gesture machine and carries out its outputs.
import AppKit
import CoreGraphics

public final class Engine {
    private let poster: ScrollPosting
    private let classifier: TargetClassifying
    private let overlay: AnchorShowing
    private var tap: EventTap!
    private var ticker: AutoscrollTicker!
    // Everything below is touched only on the tap thread.
    private var machine = GestureMachine()
    private var pressID = 0
    // While the button is held we swallow drag events, and macOS then reports the press point as the pointer
    // location, so during a hold the live position comes from the drag events themselves.
    private var livePointer: CGPoint?
    private var activationObserver: NSObjectProtocol?

    public init(poster: ScrollPosting = ScrollPoster(),
                classifier: TargetClassifying = TargetClassifier(),
                overlay: AnchorShowing = AnchorOverlay()) {
        self.poster = poster
        self.classifier = classifier
        self.overlay = overlay
        tap = EventTap { [unowned self] in self.handle($0) }
        ticker = AutoscrollTicker { [unowned self] dt in
            let cursor = self.livePointer ?? CGEvent(source: nil)?.location ?? .zero
            _ = self.feed(.tick(cursor: cursor, dt: dt))
        }
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: nil
        ) { [unowned self] _ in self.tap.perform { _ = self.feed(.appDeactivated) } }
    }

    deinit { activationObserver.map(NSWorkspace.shared.notificationCenter.removeObserver) }

    @discardableResult public func start() -> Bool { tap.start() }

    public func stop() {
        tap.perform { [self] in _ = feed(.appDeactivated) }   // tear down any gesture in flight
        tap.stop()
        overlay.hide()
    }

    private func handle(_ input: GestureInput) -> EventDisposition {
        switch input {
        case .middleDragged(_, _, let at): livePointer = at
        case .middleDown, .middleUp: livePointer = nil
        default: break
        }
        if case .middleDown(let point) = input, machine.isIdle {
            guard Prefs.enabled,
                  let app = NSWorkspace.shared.frontmostApplication,
                  kSupportedBundleIDs.contains(app.bundleIdentifier ?? "") else { return .pass }
            machine.gain = Prefs.gain
            pressID += 1
            let id = pressID
            classifier.classify(at: point, pid: app.processIdentifier) { [weak self] target in
                self?.tap.perform { [weak self] in
                    guard let self, id == self.pressID else { return }   // answer for an older press
                    _ = self.feed(.targetResolved(target))
                }
            }
        }
        return feed(input)
    }

    private func feed(_ input: GestureInput) -> EventDisposition {
        let (disposition, outputs) = machine.handle(input)
        for output in outputs {
            switch output {
            case .scroll(let delta, let at): poster.post(delta, at: at)
            case .replayMiddleClick(let at): poster.replayMiddleClick(at: at)
            case .showAnchor(let at): overlay.show(at: at)
            case .updateAnchor(let direction, let cursor): overlay.update(direction: direction, cursor: cursor)
            case .hideAnchor: overlay.hide()
            case .startTicker: ticker.start()   // on the tap thread, so the timer runs on its run loop
            case .stopTicker: ticker.stop()
            }
        }
        return disposition
    }
}
