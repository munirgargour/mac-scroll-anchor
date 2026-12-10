import SwiftUI

public struct OnboardingView: View {
    @ObservedObject var monitor: PermissionMonitor
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    public init(monitor: PermissionMonitor) { self.monitor = monitor }

    public var body: some View {
        VStack(spacing: 14) {
            if monitor.isTrusted {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 44)).foregroundStyle(.green)
                    .accessibilityHidden(true)
                Text("You're all set: middle-click in ego or Edge to try it")
                    .font(.headline).multilineTextAlignment(.center)
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
                    .accessibilityLabel("Done")
            } else {
                Image(systemName: "computermouse")
                    .font(.system(size: 44)).foregroundStyle(.tint)
                    .accessibilityHidden(true)
                Text("Allow MiddleScroll to control scrolling")
                    .font(.headline).multilineTextAlignment(.center)
                Text("MiddleScroll needs Accessibility access to see middle-button clicks in ego and Edge and to scroll for you. It ignores every other app, and nothing leaves your Mac.")
                    .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Button("Later") { dismiss() }
                        .accessibilityLabel("Later, close this window")
                    Button("Open System Settings") { monitor.openSystemSettings() }
                        .keyboardShortcut(.defaultAction)
                        .accessibilityLabel("Open System Settings to allow Accessibility access")
                }
            }
        }
        .padding(24)
        .frame(width: 420)
        .transition(.opacity)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: monitor.isTrusted)
    }
}
