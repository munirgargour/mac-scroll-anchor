import AppKit
import SwiftUI

/// Anchor icon at the press point plus a custom autoscroll cursor; hides the system pointer while showing.
/// Callable from any thread: all work hops to the main queue (FIFO, so call order is kept).
public final class AnchorOverlay: AnchorShowing {
    private var ui: AnchorOverlayUI?   // touched on the main queue only

    public init() {}

    public func show(at point: CGPoint) { onMain { $0.show(at: point) } }
    public func update(direction: CGVector, cursor: CGPoint) { onMain { $0.update(direction, cursor) } }
    public func hide() { onMain { $0.hide() } }

    private func onMain(_ body: @escaping @MainActor (AnchorOverlayUI) -> Void) {
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                let ui = self.ui ?? AnchorOverlayUI()
                self.ui = ui
                body(ui)
            }
        }
    }
}

/// Which of 8 octants (0 = east, clockwise on screen since CG y grows down), or nil for no direction.
private func octant(_ v: CGVector) -> Int? {
    guard hypot(v.dx, v.dy) > 0 else { return nil }
    return (Int((atan2(v.dy, v.dx) / (.pi / 4)).rounded()) + 8) % 8
}

@MainActor private final class OverlayModel: ObservableObject {
    @Published var visible = false
    @Published var octant: Int?
}

@MainActor private final class AnchorOverlayUI {
    private let anchorModel = OverlayModel()
    private let cursorModel = OverlayModel()
    private let anchorPanel: NSPanel
    private let cursorPanel: NSPanel
    private var generation = 0          // cancels a pending fade-out orderOut when show() races it
    private var pointerHidden = false   // keeps CGDisplayHideCursor/ShowCursor balanced
    private var sentBackgroundProperty = false

    init() {
        anchorPanel = Self.makePanel(size: 44, AnchorView(model: anchorModel))
        cursorPanel = Self.makePanel(size: 32, CursorView(model: cursorModel))
    }

    func show(at point: CGPoint) {
        generation += 1
        place(anchorPanel, at: point)
        place(cursorPanel, at: point)
        anchorModel.visible = false   // re-arm so the fade/scale-in animates
        anchorModel.octant = nil
        cursorModel.octant = nil
        anchorPanel.orderFrontRegardless()
        cursorPanel.orderFrontRegardless()
        DispatchQueue.main.async { self.anchorModel.visible = true }
        hidePointer()
    }

    func update(_ direction: CGVector, _ cursor: CGPoint) {
        place(cursorPanel, at: cursor)   // cheap path: frame only
        let o = octant(direction)
        if o != cursorModel.octant { cursorModel.octant = o; anchorModel.octant = o }
    }

    func hide() {
        generation += 1
        let g = generation
        anchorModel.visible = false
        cursorPanel.orderOut(nil)
        showPointer()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            if self.generation == g { self.anchorPanel.orderOut(nil) }
        }
    }

    private func place(_ panel: NSPanel, at cg: CGPoint) {
        // CG global is top-left origin on the main display; AppKit is bottom-left.
        let y = (NSScreen.screens.first?.frame.maxY ?? 0) - cg.y
        let s = panel.frame.size
        panel.setFrameOrigin(NSPoint(x: cg.x - s.width / 2, y: y - s.height / 2))
    }

    private static func makePanel<V: View>(size: CGFloat, _ view: V) -> NSPanel {
        let p = NSPanel(contentRect: NSRect(x: 0, y: 0, width: size, height: size),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.ignoresMouseEvents = true
        p.hidesOnDeactivate = false   // we are an accessory app that is never frontmost
        p.isReleasedWhenClosed = false
        p.level = .popUpMenu
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        p.contentView = NSHostingView(rootView: view)
        return p
    }

    // shortcut: private CGS API, upgrade if Apple removes it. UNVERIFIED on macOS 27.
    private func hidePointer() {
        guard !pointerHidden, allowCursorHidingInBackground() else { return }
        CGDisplayHideCursor(CGMainDisplayID())
        pointerHidden = true
    }

    private func showPointer() {
        guard pointerHidden else { return }
        CGDisplayShowCursor(CGMainDisplayID())
        pointerHidden = false
    }

    private func allowCursorHidingInBackground() -> Bool {
        typealias DefaultConn = @convention(c) () -> Int32
        typealias SetProp = @convention(c) (Int32, Int32, CFString, CFTypeRef) -> Int32
        guard let c = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "_CGSDefaultConnection"),   // RTLD_DEFAULT
              let s = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGSSetConnectionProperty")
        else { return false }
        if !sentBackgroundProperty {
            let cid = unsafeBitCast(c, to: DefaultConn.self)()
            sentBackgroundProperty = unsafeBitCast(s, to: SetProp.self)(cid, cid, "SetsCursorInBackground" as CFString, kCFBooleanTrue) == 0
        }
        return sentBackgroundProperty
    }
}

// MARK: - Views

private struct AnchorView: View {
    @ObservedObject var model: OverlayModel
    private let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion

    var body: some View {
        let o = model.octant
        let dx = o.map { cos(Double($0) * .pi / 4) } ?? 0
        let dy = o.map { sin(Double($0) * .pi / 4) } ?? 0
        let t = 0.38   // sin 22.5 deg: an axis lights up when the direction is within 67.5 deg of it
        ZStack {
            Circle().fill(.primary).frame(width: 4, height: 4)
            chevron("chevron.up", 0, -10, dy < -t)
            chevron("chevron.down", 0, 10, dy > t)
            chevron("chevron.left", -10, 0, dx < -t)
            chevron("chevron.right", 10, 0, dx > t)
        }
        .frame(width: 32, height: 32)
        .modifier(CircleMaterial())
        .opacity(model.visible ? 1 : 0)
        .scaleEffect(reduceMotion || model.visible ? 1 : 0.6)
        .animation(.easeInOut(duration: 0.15), value: model.visible)
        .frame(width: 44, height: 44)
        .accessibilityHidden(true)
    }

    private func chevron(_ name: String, _ x: CGFloat, _ y: CGFloat, _ on: Bool) -> some View {
        Image(systemName: name)
            .font(.system(size: 8, weight: .bold))
            .foregroundStyle(on ? Color.accentColor : Color.secondary)
            .offset(x: x, y: y)
    }
}

private struct CircleMaterial: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26, *) {
            content.glassEffect(.regular, in: .circle)
        } else {
            content.background(.regularMaterial, in: Circle())
        }
    }
}

private struct CursorView: View {
    @ObservedObject var model: OverlayModel

    var body: some View {
        ZStack {
            if let o = model.octant {
                Circle().frame(width: 6, height: 6)
                // arrow sits above the dot, then the whole 32 pt frame turns about the dot
                Image(systemName: "arrowtriangle.up.fill")
                    .font(.system(size: 10))
                    .offset(y: -10)
                    .frame(width: 32, height: 32)
                    .rotationEffect(.degrees(Double(o) * 45 + 90))
            } else {
                Image(systemName: "arrow.up.and.down.and.arrow.left.and.right").font(.system(size: 16, weight: .bold))
            }
        }
        .foregroundStyle(.black)
        .shadow(color: .white, radius: 1)   // white halo keeps it visible on dark pages
        .frame(width: 32, height: 32)
        .accessibilityHidden(true)
    }
}
