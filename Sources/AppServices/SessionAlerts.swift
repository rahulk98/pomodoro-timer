import AppKit
import Foundation
import PomodoroCore
import UserNotifications

private final class BannerPresenter: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner]
    }
}

@MainActor
public final class SessionAlerts {
    private let presenter = BannerPresenter()
    private let isInAppBundle = Bundle.main.bundleIdentifier != nil

    public init() {
        guard isInAppBundle else { return }
        UNUserNotificationCenter.current().delegate = presenter
    }

    public func requestAuthorization() {
        guard isInAppBundle else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    public func sessionFinished(_ record: SessionRecord, next: SessionKind, settings: PomodoroSettings) {
        if settings.soundEnabled {
            NSSound(named: "Glass")?.play()
        }
        guard settings.notificationsEnabled, isInAppBundle else { return }
        let content = UNMutableNotificationContent()
        switch (record.kind, next) {
        case (.focus, .longBreak):
            content.title = "Focus complete"
            content.body = "Time for a long break."
        case (.focus, _):
            content.title = "Focus complete"
            content.body = "Time for a short break."
        default:
            content.title = "Break over"
            content.body = "Ready to focus?"
        }
        let request = UNNotificationRequest(identifier: record.id.uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
