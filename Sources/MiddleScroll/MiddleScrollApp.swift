import SwiftUI
import MiddleScrollKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    let engine = Engine()
    let monitor = PermissionMonitor()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        monitor.onChange = { [engine] trusted in
            if trusted { engine.start() } else { engine.stop() }
        }
        monitor.start()
        if !monitor.isTrusted { monitor.requestPrompt() }
    }
}

@main
struct MiddleScrollApp: App {
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(monitor: delegate.monitor)
        } label: {
            MenuBarIcon(monitor: delegate.monitor)
        }
        .menuBarExtraStyle(.menu)

        Window("Welcome to MiddleScroll", id: "onboarding") {
            OnboardingView(monitor: delegate.monitor)
        }
        .windowResizability(.contentSize)

        Settings { SettingsView(monitor: delegate.monitor) }
    }
}

/// The label is the only view that exists at launch, so it opens onboarding once when untrusted.
struct MenuBarIcon: View {
    @ObservedObject var monitor: PermissionMonitor
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Image(systemName: "computermouse")
            .accessibilityLabel("MiddleScroll")
            .task {
                if !monitor.isTrusted {
                    openWindow(id: "onboarding")
                    NSApp.activate()
                }
            }
    }
}
