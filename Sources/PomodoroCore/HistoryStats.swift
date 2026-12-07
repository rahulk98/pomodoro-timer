import Foundation

public struct HistoryStats: Sendable {
    public struct DayTotal: Identifiable, Sendable {
        public let day: Date
        public let sessions: Int
        public let seconds: TimeInterval
        public var id: Date { day }
    }

    public let focusSessionsToday: Int
    public let focusSecondsToday: TimeInterval
    public let totalFocusSessions: Int
    public let totalFocusSeconds: TimeInterval
    public let currentStreakDays: Int
    public let longestStreakDays: Int

    private let today: Date
    private let calendar: Calendar
    private let totalsByDay: [Date: (sessions: Int, seconds: TimeInterval)]

    public init(records: [SessionRecord], now: Date, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        var totals: [Date: (sessions: Int, seconds: TimeInterval)] = [:]
        for record in records where record.kind == .focus && record.completed {
            let day = calendar.startOfDay(for: record.endedAt)
            let existing = totals[day] ?? (0, 0)
            totals[day] = (existing.sessions + 1, existing.seconds + record.elapsed)
        }

        self.today = today
        self.calendar = calendar
        self.totalsByDay = totals
        focusSessionsToday = totals[today]?.sessions ?? 0
        focusSecondsToday = totals[today]?.seconds ?? 0
        totalFocusSessions = totals.values.reduce(0) { $0 + $1.sessions }
        totalFocusSeconds = totals.values.reduce(0) { $0 + $1.seconds }

        let days = Set(totals.keys)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        var cursor: Date? = days.contains(today) ? today : (days.contains(yesterday) ? yesterday : nil)
        var current = 0
        while let day = cursor, days.contains(day) {
            current += 1
            cursor = calendar.date(byAdding: .day, value: -1, to: day)
        }
        currentStreakDays = current

        var longest = 0
        var run = 0
        var previous: Date?
        for day in days.sorted() {
            if let previous, calendar.date(byAdding: .day, value: 1, to: previous) == day {
                run += 1
            } else {
                run = 1
            }
            longest = max(longest, run)
            previous = day
        }
        longestStreakDays = longest
    }

    public func dailyFocus(lastDays: Int) -> [DayTotal] {
        guard lastDays > 0 else { return [] }
        return (0..<lastDays).reversed().map { offset in
            let day = calendar.date(byAdding: .day, value: -offset, to: today)!
            let total = totalsByDay[day]
            return DayTotal(day: day, sessions: total?.sessions ?? 0, seconds: total?.seconds ?? 0)
        }
    }
}
