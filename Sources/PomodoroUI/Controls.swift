import PomodoroCore
import SwiftUI

public struct PlayPauseButton: View {
    let isRunning: Bool
    let kind: SessionKind
    let diameter: CGFloat
    let action: () -> Void

    public init(isRunning: Bool, kind: SessionKind, diameter: CGFloat, action: @escaping () -> Void) {
        self.isRunning = isRunning
        self.kind = kind
        self.diameter = diameter
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Image(systemName: isRunning ? "pause.fill" : "play.fill")
                .font(.system(size: diameter * 0.34, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
                .offset(x: isRunning ? 0 : diameter * 0.03)
                .frame(width: diameter, height: diameter)
                .contentShape(Circle())
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.circle)
        .tint(kind.accent)
        .accessibilityLabel(isRunning ? "Pause" : "Start")
        .help(isRunning ? "Pause" : "Start")
    }
}

public struct IconButton: View {
    let title: String
    let systemImage: String
    let diameter: CGFloat
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    public init(_ title: String, systemImage: String, diameter: CGFloat, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.diameter = diameter
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: diameter * 0.38, weight: .medium))
                .foregroundStyle(isEnabled ? .primary : .tertiary)
                .frame(width: diameter, height: diameter)
                .contentShape(Circle())
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .tint(nil)
        .accessibilityLabel(title)
        .help(title)
    }
}

public struct SessionKindPicker: View {
    @Binding var selection: SessionKind

    public init(selection: Binding<SessionKind>) {
        _selection = selection
    }

    public var body: some View {
        Picker("Session", selection: $selection) {
            ForEach(SessionKind.allCases, id: \.self) { kind in
                Text(kind.title).tag(kind)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fixedSize()
        .tint(selection.accent)
    }
}

public struct CycleDots: View {
    let completed: Int
    let total: Int
    let kind: SessionKind
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(completed: Int, total: Int, kind: SessionKind) {
        self.completed = completed
        self.total = total
        self.kind = kind
    }

    public var body: some View {
        HStack(spacing: Spacing.s) {
            ForEach(0..<max(total, 0), id: \.self) { index in
                Circle()
                    .fill(index < completed ? kind.accent : Color.secondary.opacity(0.25))
                    .frame(width: 8, height: 8)
            }
        }
        .animation(reduceMotion ? nil : .spring(duration: 0.4, bounce: 0.3), value: completed)
        .accessibilityElement()
        .accessibilityLabel("Focus sessions")
        .accessibilityValue("\(completed) of \(total) done")
    }
}
