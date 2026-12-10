import CoreGraphics
import Foundation

public final class EventTap {
    private let handler: (GestureInput) -> EventDisposition
    private let lock = NSLock()
    // All three guarded by `lock`; `runLoop` is non-nil only while a started thread is running.
    private var tap: CFMachPort?
    private var runLoop: CFRunLoop?
    private var pending: [() -> Void] = []

    /// handler runs on the tap thread and must return immediately.
    public init(handler: @escaping (GestureInput) -> EventDisposition) { self.handler = handler }

    /// Creates the tap on a dedicated thread. Returns false if the tap could not be created (no permission).
    public func start() -> Bool {
        lock.lock(); let running = runLoop != nil; lock.unlock()
        if running { return true }
        let ready = DispatchSemaphore(value: 0)
        var ok = false
        let thread = Thread { [self] in
            let types: [CGEventType] = [.otherMouseDown, .otherMouseDragged, .otherMouseUp, .leftMouseDown,
                                        .rightMouseDown, .keyDown, .scrollWheel]
            let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
            guard let port = CGEvent.tapCreate(
                tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask,
                callback: { _, type, event, info in
                    Unmanaged<EventTap>.fromOpaque(info!).takeUnretainedValue().handle(type, event)
                },
                userInfo: Unmanaged.passUnretained(self).toOpaque())
            else { ready.signal(); return }
            let source = CFMachPortCreateRunLoopSource(nil, port, 0)!
            let rl = CFRunLoopGetCurrent()!
            CFRunLoopAddSource(rl, source, .commonModes)
            lock.lock()
            tap = port; runLoop = rl
            let queued = pending; pending = []
            lock.unlock()
            for block in queued { CFRunLoopPerformBlock(rl, CFRunLoopMode.commonModes.rawValue, block) }
            ok = true
            ready.signal()
            CFRunLoopRun()
            CFRunLoopRemoveSource(rl, source, .commonModes)
        }
        thread.name = "MiddleScroll.EventTap"
        thread.start()
        ready.wait()
        return ok
    }

    public func stop() {
        lock.lock()
        let port = tap, rl = runLoop
        tap = nil; runLoop = nil; pending = []
        lock.unlock()
        if let port { CGEvent.tapEnable(tap: port, enable: false); CFMachPortInvalidate(port) }
        if let rl { CFRunLoopStop(rl) }
    }

    /// Runs block on the tap thread (wakes its run loop).
    public func perform(_ block: @escaping () -> Void) {
        lock.lock()
        guard let rl = runLoop else { pending.append(block); lock.unlock(); return }
        lock.unlock()
        CFRunLoopPerformBlock(rl, CFRunLoopMode.commonModes.rawValue, block)
        CFRunLoopWakeUp(rl)
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            lock.lock(); let port = tap; lock.unlock()
            if let port { CGEvent.tapEnable(tap: port, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        if event.getIntegerValueField(.eventSourceUserData) == kSyntheticEventTag { return Unmanaged.passUnretained(event) }
        let input: GestureInput
        switch type {
        case .otherMouseDown, .otherMouseDragged, .otherMouseUp:
            guard event.getIntegerValueField(.mouseEventButtonNumber) == 2 else { return Unmanaged.passUnretained(event) }
            switch type {
            case .otherMouseDown: input = .middleDown(event.location)
            case .otherMouseDragged:
                input = .middleDragged(dx: Double(event.getIntegerValueField(.mouseEventDeltaX)),
                                       dy: Double(event.getIntegerValueField(.mouseEventDeltaY)),
                                       at: event.location)
            default: input = .middleUp
            }
        case .leftMouseDown, .rightMouseDown: input = .otherButtonDown
        case .keyDown:
            guard event.getIntegerValueField(.keyboardEventKeycode) == 53 else { return Unmanaged.passUnretained(event) }
            input = .escape
        case .scrollWheel: input = .wheel
        default: return Unmanaged.passUnretained(event)
        }
        return handler(input) == .swallow ? nil : Unmanaged.passUnretained(event)
    }
}
