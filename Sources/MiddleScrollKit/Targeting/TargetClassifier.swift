import ApplicationServices
import CoreGraphics
import Foundation

public final class TargetClassifier: TargetClassifying {
    private let queue = DispatchQueue(label: "middlescroll.classifier")
    private var enabledPids = Set<pid_t>()   // only touched on `queue`

    public init() {}

    /// Pure: roles are leaf first. A link below a web area is a link, otherwise a web area is the page;
    /// no web area (window or top reached) is browser chrome, so a toolbar link is chrome too.
    public static func classify(roles: [String]) -> ClickTarget {
        if roles.isEmpty { return .unknown }
        guard let web = roles.firstIndex(of: "AXWebArea") else { return .browserChrome }
        return roles[..<web].contains("AXLink") ? .link : .page
    }

    public func classify(at point: CGPoint, pid: pid_t, _ done: @escaping (ClickTarget) -> Void) {
        let lock = NSLock()
        var fired = false
        let once: (ClickTarget) -> Void = { result in
            lock.lock(); let first = !fired; fired = true; lock.unlock()
            if first { done(result) }
        }
        let deadline = Date().addingTimeInterval(0.15)
        DispatchQueue.global().asyncAfter(deadline: .now() + 0.15) { once(.unknown) }
        queue.async { [self] in
            once(Self.classify(roles: roleChain(at: point, pid: pid, deadline: deadline)))
        }
    }

    /// Role chain of the element under `point`, leaf first; empty on any AX error or past `deadline`.
    /// Not thread-safe (pid cache): run on `queue` or single-threaded (msdebug).
    public func roleChain(at point: CGPoint, pid: pid_t, deadline: Date = .distantFuture) -> [String] {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.1)
        if enabledPids.insert(pid).inserted {
            let on = kCFBooleanTrue as CFTypeRef
            // Chromium exposes web content only after one of these is set.
            if AXUIElementSetAttributeValue(app, "AXManualAccessibility" as CFString, on) != .success {
                _ = AXUIElementSetAttributeValue(app, "AXEnhancedUserInterface" as CFString, on)
            }
        }
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(app, Float(point.x), Float(point.y), &hit) == .success,
              var el = hit else { return [] }
        var roles: [String] = []
        for _ in 0..<40 where Date() < deadline {
            var role: CFTypeRef?
            guard AXUIElementCopyAttributeValue(el, kAXRoleAttribute as CFString, &role) == .success,
                  let r = role as? String else { break }
            roles.append(r)
            var parent: CFTypeRef?
            guard AXUIElementCopyAttributeValue(el, kAXParentAttribute as CFString, &parent) == .success,
                  let p = parent, CFGetTypeID(p) == AXUIElementGetTypeID() else { break }
            el = p as! AXUIElement
        }
        return roles
    }
}
