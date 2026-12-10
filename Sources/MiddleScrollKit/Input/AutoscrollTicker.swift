import Foundation

public final class AutoscrollTicker {
    private let interval: Double
    private let onTick: (_ dt: Double) -> Void
    private var timer: Timer?
    private var last = 0.0

    public init(hz: Double = 120, onTick: @escaping (_ dt: Double) -> Void) {
        interval = 1 / hz
        self.onTick = onTick
    }

    /// start() must be called on the thread whose run loop drives the ticks (the tap thread).
    public func start() {
        guard timer == nil else { return }
        last = ProcessInfo.processInfo.systemUptime
        let t = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            guard let self else { return }
            let now = ProcessInfo.processInfo.systemUptime
            let dt = min(now - self.last, 0.05)
            self.last = now
            self.onTick(dt)
        }
        RunLoop.current.add(t, forMode: .common)
        timer = t
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
    }
}
