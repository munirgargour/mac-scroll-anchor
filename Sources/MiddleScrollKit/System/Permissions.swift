import AppKit
import ApplicationServices
import Foundation

// Accessibility access is tied to the app's code signature: an ad-hoc-signed rebuild loses it (see scripts/make-signing-cert.sh).
public final class PermissionMonitor: ObservableObject {
    @Published public private(set) var isTrusted = false
    /// Called on the main thread whenever isTrusted changes.
    public var onChange: ((Bool) -> Void)?
    private var timer: Timer?
    private var prompted = false
    public init() {}

    public func start() {
        guard timer == nil else { return }
        isTrusted = AXIsProcessTrusted()
        onChange?(isTrusted)
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            let now = AXIsProcessTrusted()
            guard now != self.isTrusted else { return }
            self.isTrusted = now
            self.onChange?(now)
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    public func requestPrompt() {
        guard !prompted else { return }
        prompted = true
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    public func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
