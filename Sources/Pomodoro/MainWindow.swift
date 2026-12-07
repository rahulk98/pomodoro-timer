import HistoryFeature
import PomodoroCore
import PomodoroUI
import SwiftUI
import TimerFeature

enum Pane: String, CaseIterable, Identifiable {
    case timer, history

    var id: Self { self }

    var title: String {
        switch self {
        case .timer: "Timer"
        case .history: "History"
        }
    }

    var symbolName: String {
        switch self {
        case .timer: "timer"
        case .history: "chart.bar.xaxis"
        }
    }
}

struct MainWindow: View {
    @Environment(PomodoroModel.self) private var model
    @AppStorage("selectedPane") private var pane = Pane.timer

    var body: some View {
        NavigationSplitView {
            List(Pane.allCases, selection: Binding<Pane?>(get: { pane }, set: { pane = $0 ?? pane })) { pane in
                Label(pane.title, systemImage: pane.symbolName)
                    .listItemTint(model.kind.accent)
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 180, max: 240)
            .safeAreaInset(edge: .bottom) {
                TodaySummary()
            }
        } detail: {
            switch pane {
            case .timer: TimerView().toolbar(removing: .title)
            case .history: HistoryView()
            }
        }
        .navigationTitle(pane.title)
        .tint(model.kind.accent)
        .frame(minWidth: 760, minHeight: 580)
    }
}

struct TodaySummary: View {
    @Environment(PomodoroModel.self) private var model

    var body: some View {
        let done = model.stats.focusSessionsToday
        let goal = model.settings.dailyGoal
        let focused = shortDuration(model.stats.focusSecondsToday)
        HStack(spacing: Spacing.m) {
            ProgressView(value: Double(min(done, goal)), total: Double(goal))
                .progressViewStyle(.circular)
                .controlSize(.small)
                .tint(model.kind.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(done) of \(goal) sessions")
                    .font(.callout.monospacedDigit())
                Text("\(focused) focused")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Today, \(done) of \(goal) focus sessions, \(focused) focused")
        .padding(Spacing.l)
    }
}
