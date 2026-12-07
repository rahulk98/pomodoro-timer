import PomodoroCore
import PomodoroUI
import SwiftUI

public struct TimerView: View {
    @Environment(PomodoroModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init() {}

    public var body: some View {
        GeometryReader { proxy in
            let ringDiameter = ringDiameter(for: proxy.size)
            VStack(spacing: 0) {
                Spacer(minLength: Spacing.xl)
                hero(diameter: ringDiameter)
                Spacer(minLength: Spacing.xl)
                controls
                footer
                    .padding(.top, Spacing.xl)
                    .padding(.bottom, Spacing.xl)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, Spacing.xl)
        .background { AmbientWash(kind: model.kind, isBreathing: model.runState == .running && !reduceMotion) }
        .frame(minWidth: 420, minHeight: 480)
        .toolbar {
            ToolbarItem(placement: .principal) {
                SessionKindPicker(selection: Binding(get: { model.kind }, set: { model.select($0) }))
            }
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.5), value: model.kind)
        .animation(reduceMotion ? nil : .spring(duration: 0.45, bounce: 0.2), value: model.runState)
    }

    private func ringDiameter(for size: CGSize) -> CGFloat {
        let fromHeight = size.height - 220
        let fromWidth = size.width * 0.7
        return (min(max(min(fromHeight, fromWidth), 220), 360) / 4).rounded(.down) * 4
    }

    private func hero(diameter: CGFloat) -> some View {
        let lastCompleted = model.history.first { $0.completed }
        return ZStack {
            ProgressRing(progress: model.progress, kind: model.kind)
                .frame(width: diameter, height: diameter)
            Text(model.formattedRemaining)
                .font(.timerDigits(.hero))
                .contentTransition(.numericText(countsDown: true))
                .animation(reduceMotion ? nil : .snappy, value: model.formattedRemaining)
                .foregroundStyle(model.runState == .paused ? .secondary : .primary)
                .scaleEffect(diameter / 280)
            stateLine
                .offset(y: -diameter * 0.2)
            CycleDots(completed: model.completedFocusInCycle, total: model.settings.sessionsBeforeLongBreak, kind: model.kind)
                .offset(y: diameter * 0.2)
        }
        .frame(width: diameter, height: diameter)
        .sessionCompletion(trigger: lastCompleted?.id, kind: lastCompleted?.kind ?? model.kind)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.kind.title)
        .accessibilityValue(accessibilityValue)
    }

    private var stateLine: some View {
        let isPaused = model.runState == .paused
        return Label(isPaused ? "Paused" : model.kind.title, systemImage: isPaused ? "pause.fill" : model.kind.symbolName)
            .font(.callout.weight(.semibold))
            .foregroundStyle(.secondary)
            .labelStyle(StateLabelStyle(tint: isPaused ? .secondary : model.kind.accent))
            .contentTransition(.symbolEffect(.replace))
    }

    private var controls: some View {
        GlassEffectContainer(spacing: Spacing.l) {
            HStack(spacing: Spacing.xl) {
                IconButton("Reset", systemImage: "arrow.counterclockwise", diameter: 44) { model.reset() }
                    .disabled(model.runState == .idle)
                PlayPauseButton(isRunning: model.runState == .running, kind: model.kind, diameter: 72) { model.toggle() }
                    .keyboardShortcut(.space, modifiers: [])
                IconButton("Skip", systemImage: "forward.end.fill", diameter: 44) { model.skip() }
            }
        }
    }

    private var footer: some View {
        let stats = model.stats
        let goal = model.settings.dailyGoal
        let goalMet = stats.focusSessionsToday >= goal
        return HStack(spacing: Spacing.xl) {
            Label("\(stats.focusSessionsToday) of \(goal) sessions today", systemImage: goalMet ? "checkmark.circle.fill" : "target")
            if stats.focusSecondsToday > 0 {
                Label(shortDuration(stats.focusSecondsToday) + " focused", systemImage: "clock")
            }
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }

    private var accessibilityValue: String {
        let time = Duration.seconds(model.remaining.rounded(.up)).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide))
        let state = switch model.runState {
        case .idle: "not started"
        case .running: "running"
        case .paused: "paused"
        }
        return "\(time) remaining, \(state)"
    }
}

private struct StateLabelStyle: LabelStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Spacing.xs + 2) {
            configuration.icon.foregroundStyle(tint)
            configuration.title
        }
    }
}

private struct AmbientWash: View {
    let kind: SessionKind
    let isBreathing: Bool
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { proxy in
            let radius = max(proxy.size.width, proxy.size.height) * 0.9
            RadialGradient(
                colors: [kind.accent.opacity(colorScheme == .dark ? 0.12 : 0.08), kind.accent.opacity(0)],
                center: UnitPoint(x: 0.5, y: 0.38),
                startRadius: 0,
                endRadius: radius
            )
            .phaseAnimator(isBreathing ? [false, true] : [false]) { content, expanded in
                content
                    .opacity(expanded ? 1 : 0.65)
                    .scaleEffect(expanded ? 1.08 : 1)
            } animation: { _ in
                .easeInOut(duration: 4)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
