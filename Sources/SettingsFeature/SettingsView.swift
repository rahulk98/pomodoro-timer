import AppServices
import PomodoroCore
import PomodoroUI
import SwiftUI

public struct SettingsView: View {
    private enum Page: Hashable { case timer, general }

    @Environment(PomodoroModel.self) private var model
    @State private var tab = Page.timer
    @State private var launchAtLogin = false

    public init() {}

    public var body: some View {
        @Bindable var model = model
        TabView(selection: $tab) {
            Tab("Timer", systemImage: "timer", value: Page.timer) {
                Form {
                    Section("Durations") {
                        DurationRow(kind: .focus, minutes: $model.settings.focusMinutes, range: PomodoroSettings.focusRange)
                        DurationRow(kind: .shortBreak, minutes: $model.settings.shortBreakMinutes, range: PomodoroSettings.shortBreakRange)
                        DurationRow(kind: .longBreak, minutes: $model.settings.longBreakMinutes, range: PomodoroSettings.longBreakRange)
                    }
                    Section {
                        CountRow(title: "Long break after", unit: "sessions", value: $model.settings.sessionsBeforeLongBreak, range: PomodoroSettings.sessionsRange)
                        CountRow(title: "Daily goal", unit: "sessions", value: $model.settings.dailyGoal, range: PomodoroSettings.dailyGoalRange)
                    } header: {
                        Text("Cycle")
                    } footer: {
                        Text("A long break replaces the short break after every \(model.settings.sessionsBeforeLongBreak) focus sessions.")
                    }
                    Section("Automation") {
                        LabeledToggle("Start breaks automatically", isOn: $model.settings.autoStartBreaks)
                        LabeledToggle("Start focus sessions automatically", isOn: $model.settings.autoStartFocus)
                    }
                }
                .formStyle(.grouped)
            }
            Tab("General", systemImage: "gearshape", value: Page.general) {
                Form {
                    Section("Alerts") {
                        LabeledToggle("Play sound when a session ends", isOn: $model.settings.soundEnabled)
                        LabeledToggle("Show notifications", isOn: $model.settings.notificationsEnabled)
                    }
                    Section("Menu bar") {
                        LabeledToggle("Show remaining time in menu bar", isOn: $model.settings.showTimeInMenuBar)
                    }
                    Section("Login") {
                        LabeledToggle("Open at login", isOn: $launchAtLogin)
                    }
                }
                .formStyle(.grouped)
            }
        }
        .frame(width: 460, height: tab == .timer ? 530 : 360)
        .onAppear { launchAtLogin = LaunchAtLogin.isEnabled }
        .onChange(of: launchAtLogin) { _, newValue in
            guard newValue != LaunchAtLogin.isEnabled else { return }
            LaunchAtLogin.isEnabled = newValue
            launchAtLogin = LaunchAtLogin.isEnabled
        }
    }
}

private struct LabeledToggle: View {
    let title: String
    @Binding var isOn: Bool

    init(_ title: String, isOn: Binding<Bool>) {
        self.title = title
        _isOn = isOn
    }

    var body: some View {
        Toggle(title, isOn: $isOn)
            .accessibilityLabel(title)
    }
}

private struct DurationRow: View {
    let kind: SessionKind
    @Binding var minutes: Int
    let range: ClosedRange<Int>

    private var name: String { kind.title.prefix(1) + kind.title.dropFirst().lowercased() }

    var body: some View {
        LabeledContent {
            NumberStepper(value: $minutes, range: range, unit: "min", label: name)
        } label: {
            Label {
                Text(name)
            } icon: {
                Image(systemName: kind.symbolName)
                    .foregroundStyle(kind.accent)
                    .frame(width: 20)
            }
        }
    }
}

private struct CountRow: View {
    let title: String
    let unit: String
    @Binding var value: Int
    let range: ClosedRange<Int>

    var body: some View {
        LabeledContent(title) {
            NumberStepper(value: $value, range: range, unit: unit, label: title)
        }
    }
}

private struct NumberStepper: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    let unit: String
    let label: String

    var body: some View {
        HStack(spacing: Spacing.s) {
            TextField(label, value: clamped, format: .number)
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .frame(width: 44)
                .monospacedDigit()
            Text(unit)
                .foregroundStyle(.secondary)
                .frame(width: 56, alignment: .leading)
            Stepper(label, value: $value, in: range)
                .labelsHidden()
        }
    }

    private var clamped: Binding<Int> {
        Binding(
            get: { value },
            set: { value = min(max($0, range.lowerBound), range.upperBound) }
        )
    }
}
