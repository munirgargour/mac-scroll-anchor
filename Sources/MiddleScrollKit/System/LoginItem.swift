import ServiceManagement

public enum LoginItem {
    public static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }
    public static func set(_ on: Bool) throws {
        if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
    }
}
