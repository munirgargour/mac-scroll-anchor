import Foundation

public enum Prefs {
    public static let enabledKey = "enabled"
    public static let gainKey = "autoscrollGain"
    public static var enabled: Bool { UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true }
    public static var gain: Double { UserDefaults.standard.object(forKey: gainKey) as? Double ?? 1.0 }
}
