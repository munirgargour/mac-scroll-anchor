import SwiftUI
import MiddleScrollKit

struct SettingsView: View {
    @ObservedObject var monitor: PermissionMonitor
    @AppStorage(Prefs.gainKey) private var gain = 1.0
    @State private var launchAtLogin = LoginItem.isEnabled
    @State private var loginError: String?

    var body: some View {
        Form {
            Section {
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, on in
                        do { try LoginItem.set(on); loginError = nil } catch {
                            loginError = error.localizedDescription
                            launchAtLogin = LoginItem.isEnabled
                        }
                    }
                if let loginError { Text(loginError).font(.caption).foregroundStyle(.red) }
            }
            Section {
                Slider(value: $gain, in: 0.5...3) {
                    Text("Autoscroll speed")
                } minimumValueLabel: {
                    Text("Slow")
                } maximumValueLabel: {
                    Text("Fast")
                }
            }
            Section {
                LabeledContent("Accessibility") {
                    HStack {
                        if monitor.isTrusted {
                            Label("Granted", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                        } else {
                            Label("Not granted", systemImage: "xmark.circle.fill").foregroundStyle(.secondary)
                        }
                        Button("Open System Settings…") { monitor.openSystemSettings() }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }
}
