import Foundation
import Testing
@testable import PomodoroCore

@Suite struct StatsTests {
    let now = utcDate(2026, 6, 15, 14)

    func stats(_ records: [SessionRecord]) -> HistoryStats {
        HistoryStats(records: records, now: now, calendar: utcCalendar)
    }

    @Test func empty() {
        let stats = stats([])
        #expect(stats.focusSessionsToday == 0)
        #expect(stats.totalFocusSessions == 0)
        #expect(stats.currentStreakDays == 0)
        #expect(stats.longestStreakDays == 0)
    }

    @Test func todayCountsOnlyCompletedFocus() {
        let records = [
            focusRecord(endedAt: utcDate(2026, 6, 15, 9)),
            focusRecord(endedAt: utcDate(2026, 6, 15, 10), elapsed: 1200),
            focusRecord(endedAt: utcDate(2026, 6, 15, 11), completed: false, elapsed: 300),
            SessionRecord(kind: .shortBreak, startedAt: utcDate(2026, 6, 15, 12), endedAt: utcDate(2026, 6, 15, 12, 5), plannedDuration: 300, elapsed: 300, completed: true),
            focusRecord(endedAt: utcDate(2026, 6, 14, 9)),
        ]
        let stats = stats(records)
        #expect(stats.focusSessionsToday == 2)
        #expect(stats.focusSecondsToday == 2700)
        #expect(stats.totalFocusSessions == 3)
        #expect(stats.totalFocusSeconds == 4200)
    }

    @Test func dayBoundaryUsesCalendarTimeZone() {
        let late = utcDate(2026, 6, 14, 23, 59)
        let early = utcDate(2026, 6, 15, 0, 1)
        let stats = stats([focusRecord(endedAt: late), focusRecord(endedAt: early)])
        #expect(stats.focusSessionsToday == 1)
    }

    @Test func streakIncludingToday() {
        let records = [15, 14, 13].map { focusRecord(endedAt: utcDate(2026, 6, $0, 10)) }
        let stats = stats(records)
        #expect(stats.currentStreakDays == 3)
        #expect(stats.longestStreakDays == 3)
    }

    @Test func yesterdayStillCounts() {
        let records = [14, 13].map { focusRecord(endedAt: utcDate(2026, 6, $0, 10)) }
        let stats = stats(records)
        #expect(stats.focusSessionsToday == 0)
        #expect(stats.currentStreakDays == 2)
    }

    @Test func streakBrokenByGap() {
        let records = [12, 11].map { focusRecord(endedAt: utcDate(2026, 6, $0, 10)) }
        let stats = stats(records)
        #expect(stats.currentStreakDays == 0)
        #expect(stats.longestStreakDays == 2)
    }

    @Test func longestStreakIsIndependentOfCurrent() {
        let days = [15, 5, 4, 3, 2, 1]
        let stats = stats(days.map { focusRecord(endedAt: utcDate(2026, 6, $0, 10)) })
        #expect(stats.currentStreakDays == 1)
        #expect(stats.longestStreakDays == 5)
    }

    @Test func streakCrossesMonthBoundary() {
        let records = [utcDate(2026, 5, 30), utcDate(2026, 5, 31), utcDate(2026, 6, 1)].map { focusRecord(endedAt: $0) }
        #expect(stats(records).longestStreakDays == 3)
    }

    @Test func incompleteAndBreakDaysDoNotCountForStreak() {
        let records = [focusRecord(endedAt: utcDate(2026, 6, 15, 9), completed: false, elapsed: 100)]
        #expect(stats(records).currentStreakDays == 0)
    }

    @Test func multipleSessionsPerDayCountOnceForStreak() {
        let records = [9, 10, 11].map { focusRecord(endedAt: utcDate(2026, 6, 15, $0)) }
        let stats = stats(records)
        #expect(stats.currentStreakDays == 1)
        #expect(stats.longestStreakDays == 1)
    }

    @Test func dailyFocusIncludesZeroDaysOldestFirst() {
        let records = [
            focusRecord(endedAt: utcDate(2026, 6, 15, 9)),
            focusRecord(endedAt: utcDate(2026, 6, 15, 10)),
            focusRecord(endedAt: utcDate(2026, 6, 13, 10), elapsed: 600),
            focusRecord(endedAt: utcDate(2026, 6, 1, 10)),
        ]
        let days = stats(records).dailyFocus(lastDays: 4)
        #expect(days.count == 4)
        #expect(days.map(\.day) == [utcDate(2026, 6, 12, 0), utcDate(2026, 6, 13, 0), utcDate(2026, 6, 14, 0), utcDate(2026, 6, 15, 0)])
        #expect(days.map(\.sessions) == [0, 1, 0, 2])
        #expect(days.map(\.seconds) == [0, 600, 0, 3000])
    }

    @Test func dailyFocusNonPositiveIsEmpty() {
        #expect(stats([]).dailyFocus(lastDays: 0).isEmpty)
    }
}
