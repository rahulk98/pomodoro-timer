import AppKit
import PomodoroCore
import PomodoroUI
import SwiftUI

public struct MenuBarPanel: View {
    @Environment(PomodoroModel.self) private var model
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            SessionKindPicker(selection: Binding(get: { model.kind }, set: { model.select($0) }))
                .padding(.top, Spacing.l)
            hero
                .padding(.top, Spacing.l)
            Text(stateText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .contentTransition(.opacity)
                .padding(.top, Spacing.m)
            controls
                .padding(.top, Spacing.m)
            Divider()
                .padding(.horizontal, Spacing.l)
                .padding(.top, Spacing.l)
            today
                .padding(.horizontal, Spacing.l)
                .padding(.vertical, Spacing.m)
            Divider()
                .padding(.horizontal, Spacing.l)
            footer
                .padding(Spacing.s)
        }
        .frame(width: 320)
        .animation(reduceMotion ? nil : .spring(duration: 0.35), value: model.kind)
        .animation(reduceMotion ? nil : .spring(duration: 0.35), value: model.runState)
    }

    private var hero: some View {
        ZStack {
            ProgressRing(progress: model.progress, kind: model.kind)
            VStack(spacing: Spacing.s) {
                Text(model.formattedRemaining)
                    .font(.timerDigits(.panel))
                    .contentTransition(.numericText(countsDown: true))
                    .accessibilityLabel("Time remaining")
                    .accessibilityValue(model.formattedRemaining)
                CycleDots(
                    completed: model.completedFocusInCycle,
                    total: model.settings.sessionsBeforeLongBreak,
                    kind: model.kind
                )
            }
            .padding(.top, Spacing.m)
        }
        .frame(width: 150, height: 150)
    }

    private var controls: some View {
        GlassEffectContainer(spacing: Spacing.l) {
            HStack(spacing: Spacing.l) {
                IconButton("Reset", systemImage: "arrow.counterclockwise", diameter: 36) { model.reset() }
                    .keyboardShortcut("r", modifiers: .command)
                    .disabled(model.runState == .idle)
                PlayPauseButton(isRunning: model.runState == .running, kind: model.kind, diameter: 44) {
                    model.toggle()
                }
                .keyboardShortcut(.space, modifiers: [])
                IconButton("Skip", systemImage: "forward.end.fill", diameter: 36) { model.skip() }
                    .keyboardShortcut(.rightArrow, modifiers: .command)
            }
        }
    }

    private var today: some View {
        HStack(spacing: Spacing.m) {
            TodayFigure(
                value: "\(model.stats.focusSessionsToday) of \(model.settings.dailyGoal)",
                label: "Sessions today",
                systemImage: "checkmark.circle.fill"
            )
            TodayFigure(
                value: shortDuration(model.stats.focusSecondsToday),
                label: "Focused today",
                systemImage: "clock.circle.fill"
            )
        }
    }

    private var footer: some View {
        VStack(spacing: 0) {
            MenuRow("Open Pomodoro") {
                NSApp.activate()
                openWindow(id: "main")
            }
            MenuRow("Settings...", shortcut: "\u{2318},") {
                NSApp.activate()
                openSettings()
            }
            .keyboardShortcut(",", modifiers: .command)
            MenuRow("Quit Pomodoro", shortcut: "\u{2318}Q") {
                NSApp.terminate(nil)
            }
            .keyboardShortcut("q", modifiers: .command)
        }
    }

    private var stateText: String {
        switch model.runState {
        case .idle: "Ready to start"
        case .paused: "Paused"
        case .running:
            "Ends at \(Date.now.addingTimeInterval(model.remaining).formatted(date: .omitted, time: .shortened))"
        }
    }
}

private struct TodayFigure: View {
    let value: String
    let label: String
    let systemImage: String

    var body: some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: systemImage)
                .font(.system(size: 20))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(SessionKind.focus.accent)
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.system(.callout, design: .rounded, weight: .semibold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value)
    }
}

private struct MenuRow: View {
    let title: String
    let shortcut: String?
    let action: () -> Void

    init(_ title: String, shortcut: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.shortcut = shortcut
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                Spacer()
                if let shortcut {
                    Text(shortcut)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(MenuRowStyle())
    }
}

private struct MenuRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        MenuRowBody(configuration: configuration)
    }
}

private struct MenuRowBody: View {
    let configuration: ButtonStyle.Configuration
    @State private var isHovered = false

    var body: some View {
        configuration.label
            .font(.body)
            .padding(.horizontal, Spacing.s)
            .frame(height: 24)
            .contentShape(Rectangle())
            .background {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(.primary.opacity(highlightOpacity))
            }
            .onHover { isHovered = $0 }
    }

    private var highlightOpacity: Double {
        if configuration.isPressed { return 0.16 }
        return isHovered ? 0.09 : 0
    }
}
