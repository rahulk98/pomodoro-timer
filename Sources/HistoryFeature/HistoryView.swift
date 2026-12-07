import Charts
import PomodoroCore
import PomodoroUI
import SwiftUI

public struct HistoryView: View {
    @Environment(PomodoroModel.self) private var model
    @State private var rangeDays = 14
    @State private var selectedDay: Date?
    @State private var confirmingClear = false

    public init() {}

    public var body: some View {
        let stats = model.stats
        return Group {
            if model.history.isEmpty {
                ContentUnavailableView(
                    "No sessions yet",
                    systemImage: "chart.bar.xaxis",
                    description: Text("Finished focus sessions and breaks show up here.")
                )
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.xl) {
                        StatsRow(stats: stats, dailyGoal: model.settings.dailyGoal)
                        FocusChartCard(stats: stats, rangeDays: $rangeDays, selectedDay: $selectedDay)
                        SessionLog(groups: DayGroup.grouped(model.history), onDelete: model.deleteRecord(id:), onClear: { confirmingClear = true })
                    }
                    .padding(Spacing.xl)
                    .frame(maxWidth: 960)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .confirmationDialog("Clear all history?", isPresented: $confirmingClear, titleVisibility: .visible) {
            Button("Clear History", role: .destructive) { model.clearHistory() }
        } message: {
            Text("This permanently deletes all \(model.history.count) recorded sessions.")
        }
    }
}

private func visibleDuration(_ seconds: TimeInterval) -> String {
    seconds > 0 && seconds < 60 ? "<1m" : shortDuration(seconds)
}

private func spokenDuration(_ seconds: TimeInterval) -> String {
    if seconds < 60 { return "less than a minute" }
    return Duration.seconds(Int(seconds)).formatted(.units(allowed: [.hours, .minutes], width: .wide))
}

private struct StatsRow: View {
    let stats: HistoryStats
    let dailyGoal: Int

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Spacing.m) { tiles }
                .frame(minWidth: 560)
            Grid(horizontalSpacing: Spacing.m, verticalSpacing: Spacing.m) {
                GridRow { sessionsTile; focusTodayTile }
                GridRow { streakTile; totalTile }
            }
        }
    }

    @ViewBuilder private var tiles: some View {
        sessionsTile
        focusTodayTile
        streakTile
        totalTile
    }

    private var sessionsTile: some View {
        StatTile(value: "\(stats.focusSessionsToday) of \(dailyGoal)", label: "Sessions today", systemImage: "checkmark.circle.fill")
    }

    private var focusTodayTile: some View {
        StatTile(value: shortDuration(stats.focusSecondsToday), label: "Focus today", systemImage: "clock.fill")
    }

    private var streakTile: some View {
        StatTile(
            value: stats.currentStreakDays == 1 ? "1 day" : "\(stats.currentStreakDays) days",
            label: "Current streak",
            systemImage: "flame.fill"
        )
    }

    private var totalTile: some View {
        StatTile(value: shortDuration(stats.totalFocusSeconds), label: "Total focus", systemImage: "hourglass")
    }
}

private struct FocusChartCard: View {
    let stats: HistoryStats
    @Binding var rangeDays: Int
    @Binding var selectedDay: Date?

    private var days: [HistoryStats.DayTotal] { stats.dailyFocus(lastDays: rangeDays) }

    var body: some View {
        let days = days
        let average = days.reduce(0) { $0 + $1.seconds } / Double(max(days.count, 1))
        let selected = selectedDay.flatMap { day in days.first { Calendar.current.isDate($0.day, inSameDayAs: day) } }
        Card {
            VStack(alignment: .leading, spacing: Spacing.l) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text("Focus time")
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        Text(readout(selected: selected, average: average))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .contentTransition(.numericText())
                    }
                    Spacer()
                    Picker("Range", selection: $rangeDays) {
                        Text("7 days").tag(7)
                        Text("14 days").tag(14)
                        Text("30 days").tag(30)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                }
                chart(days: days, average: average, selected: selected)
                    .frame(height: 200)
            }
        }
    }

    private func readout(selected: HistoryStats.DayTotal?, average: TimeInterval) -> String {
        if let selected {
            return "\(selected.day.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())): \(shortDuration(selected.seconds))"
        }
        return "Average \(visibleDuration(average)) per day"
    }

    private func chart(days: [HistoryStats.DayTotal], average: TimeInterval, selected: HistoryStats.DayTotal?) -> some View {
        let today = Calendar.current.startOfDay(for: .now)
        let gradient = LinearGradient(gradient: SessionKind.focus.gradient, startPoint: .bottom, endPoint: .top)
        let peak = max(days.map { $0.seconds / 60 }.max() ?? 0, 30)
        let step: Double = peak <= 90 ? 30 : (peak <= 240 ? 60 : 120)
        let top = (peak / step).rounded(.up) * step
        return Chart {
            ForEach(days) { day in
                let emphasized = selected.map { $0.id == day.id } ?? Calendar.current.isDate(day.day, inSameDayAs: today)
                BarMark(x: .value("Day", day.day, unit: .day), y: .value("Minutes", day.seconds / 60), width: .ratio(0.62))
                    .clipShape(.rect(cornerRadius: 4, style: .continuous))
                    .foregroundStyle(gradient)
                    .opacity(emphasized ? 1 : 0.7)
                    .accessibilityLabel(day.day.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                    .accessibilityValue("\(shortDuration(day.seconds)), \(day.sessions) focus sessions")
            }
            if average > 0 {
                RuleMark(y: .value("Average", average / 60))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(Color.primary.opacity(0.35))
                    .accessibilityHidden(true)
            }
        }
        .chartYScale(domain: 0...top)
        .chartXSelection(value: $selectedDay)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: rangeDays == 30 ? 7 : (rangeDays == 14 ? 2 : 1))) { value in
                AxisValueLabel(centered: true, anchor: .top) {
                    if let date = value.as(Date.self) {
                        Text(rangeDays == 7 ? date.formatted(.dateTime.weekday(.abbreviated)) : date.formatted(.dateTime.month(.abbreviated).day()))
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .trailing, values: Array(stride(from: 0.0, through: top, by: step))) { value in
                AxisGridLine().foregroundStyle(.separator.opacity(0.5))
                AxisValueLabel {
                    if let minutes = value.as(Double.self) {
                        Text(minutes == 0 ? "0" : shortDuration(minutes * 60))
                    }
                }
            }
        }
        .accessibilityLabel("Focus time per day, last \(rangeDays) days")
    }
}

private struct DayGroup: Identifiable {
    let day: Date
    let records: [SessionRecord]
    var id: Date { day }

    static func grouped(_ records: [SessionRecord]) -> [DayGroup] {
        let calendar = Calendar.current
        var groups: [DayGroup] = []
        var current: [SessionRecord] = []
        var currentDay: Date?
        for record in records {
            let day = calendar.startOfDay(for: record.endedAt)
            if day != currentDay {
                if let currentDay { groups.append(DayGroup(day: currentDay, records: current)) }
                currentDay = day
                current = []
            }
            current.append(record)
        }
        if let currentDay { groups.append(DayGroup(day: currentDay, records: current)) }
        return groups
    }

    var title: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return "Today" }
        if calendar.isDateInYesterday(day) { return "Yesterday" }
        return day.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
    }

    var summary: String {
        let completed = records.filter { $0.kind == .focus && $0.completed }
        if completed.isEmpty { return "No completed focus" }
        return "\(shortDuration(completed.reduce(0) { $0 + $1.elapsed })) focused, \(completed.count) completed"
    }
}

private struct SessionLog: View {
    let groups: [DayGroup]
    let onDelete: (UUID) -> Void
    let onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.l) {
            HStack {
                Text("Sessions")
                    .font(.title3.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Clear History...", role: .destructive, action: onClear)
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)
            }
            LazyVStack(alignment: .leading, spacing: Spacing.l) {
                ForEach(groups) { group in
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(group.title)
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text(group.summary)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        VStack(spacing: 0) {
                            ForEach(group.records) { record in
                                if record.id != group.records.first?.id {
                                    Rectangle().fill(.separator.opacity(0.5)).frame(height: 0.5).padding(.leading, 56)
                                }
                                SessionRow(record: record) { onDelete(record.id) }
                            }
                        }
                        .cardBackground()
                    }
                }
            }
        }
    }
}

private struct SessionRow: View {
    let record: SessionRecord
    let onDelete: () -> Void

    private var startText: String { record.startedAt.formatted(.dateTime.hour().minute()) }

    var body: some View {
        HStack(spacing: Spacing.m) {
            Image(systemName: record.kind.symbolName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(record.kind.accent)
                .frame(width: 32, height: 32)
                .background(record.kind.accent.opacity(0.14), in: Circle())
                .opacity(record.completed ? 1 : 0.7)
            VStack(alignment: .leading, spacing: 2) {
                Text(record.kind.title)
                    .font(.body)
                Text(record.completed ? startText : "\(startText), ended early")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(visibleDuration(record.elapsed))
                .font(.system(.body, design: .rounded).monospacedDigit())
                .foregroundStyle(record.completed ? .primary : .secondary)
        }
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.s)
        .contentShape(Rectangle())
        .focusable()
        .onDeleteCommand(perform: onDelete)
        .contextMenu {
            Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(record.kind.title), \(startText), \(spokenDuration(record.elapsed))\(record.completed ? "" : ", ended early")")
        .accessibilityAction(named: "Delete", onDelete)
    }
}
