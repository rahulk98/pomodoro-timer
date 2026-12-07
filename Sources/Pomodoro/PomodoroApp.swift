import AppKit
import AppServices
import MenuBarFeature
import PomodoroCore
import SettingsFeature
import SwiftUI

@main
struct PomodoroApp: App {
    private let model: PomodoroModel
    private let alerts: SessionAlerts

    init() {
        let model = PomodoroModel.live()
        let alerts = SessionAlerts()
        model.onSessionFinished = { [unowned model] record, next in
            alerts.sessionFinished(record, next: next, settings: model.settings)
        }
        if model.settings.notificationsEnabled {
            alerts.requestAuthorization()
        }
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { model.reset() }
        }
        self.model = model
        self.alerts = alerts
    }

    var body: some Scene {
        Window("Pomodoro", id: "main") {
            MainWindow()
                .environment(model)
        }
        .defaultSize(width: 860, height: 640)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) {}
            TimerCommands(model: model)
        }

        MenuBarExtra {
            MenuBarPanel()
                .environment(model)
        } label: {
            MenuBarLabel()
                .environment(model)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environment(model)
                .onChange(of: model.settings.notificationsEnabled) { _, enabled in
                    if enabled { alerts.requestAuthorization() }
                }
        }
    }
}
