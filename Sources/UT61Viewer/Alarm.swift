import AppKit
import Foundation
import UserNotifications

enum AlarmLevel: Equatable {
    case ok, below, above
}

/// Alarm limits, in the unit the meter is currently showing.
struct AlarmConfig: Equatable {
    var enabled: Bool
    var low: Double?
    var high: Double?
    var sound = true
    var notify = true

    func evaluate(_ value: Double) -> AlarmLevel {
        guard enabled else { return .ok }
        if let low, value < low { return .below }
        if let high, value > high { return .above }
        return .ok
    }
}

/// Tracks the alarm level and reports only transitions into an alarm,
/// so a reading that stays out of range alerts once, not on every sample.
struct AlarmTracker {
    private(set) var level: AlarmLevel = .ok

    /// Returns the new level when the reading enters `.below` or `.above`, otherwise nil.
    mutating func update(_ value: Double, config: AlarmConfig) -> AlarmLevel? {
        let new = config.evaluate(value)
        defer { level = new }
        return new != level && new != .ok ? new : nil
    }

    mutating func reset() {
        level = .ok
    }
}

/// Sound and system notification for alarms.
enum AlarmAlert {
    /// UserNotifications needs a real app bundle (not `swift run`).
    private static var canNotify: Bool { Bundle.main.bundleIdentifier != nil }

    static func requestPermission() {
        guard canNotify else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func fire(_ level: AlarmLevel, reading: String, limit: String, config: AlarmConfig) {
        if config.sound {
            (NSSound(named: "Sosumi") ?? NSSound(named: "Funk"))?.play()
        }
        guard config.notify, canNotify else { return }
        let content = UNMutableNotificationContent()
        content.title = NSLocalizedString("UT61 Viewer alarm", comment: "Notification title")
        let format = level == .above
            ? NSLocalizedString("Reading %@ is above %@", comment: "Alarm notification")
            : NSLocalizedString("Reading %@ is below %@", comment: "Alarm notification")
        content.body = String(format: format, reading, limit)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
