import SwiftUI
import MiddleScrollKit

struct MenuContent: View {
    @ObservedObject var monitor: PermissionMonitor
    @AppStorage(Prefs.enabledKey) private var enabled = true
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Toggle("Enabled", isOn: $enabled)
        if !monitor.isTrusted {
            Button("Needs Accessibility Access…") {
                openWindow(id: "onboarding")
                NSApp.activate()
            }
        }
        Divider()
        SettingsLink { Text("Settings…") }
            .keyboardShortcut(",")
            .simultaneousGesture(TapGesture().onEnded { NSApp.activate() })
        Button("About MiddleScroll") {
            NSApp.activate()
            NSApp.orderFrontStandardAboutPanel(nil)
        }
        Divider()
        Button("Quit MiddleScroll") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
