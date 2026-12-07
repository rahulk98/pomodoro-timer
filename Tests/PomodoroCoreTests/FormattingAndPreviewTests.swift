import Foundation
import Testing
@testable import PomodoroCore

@MainActor @Suite struct FormattingAndPreviewTests {
    @Test func freshSessionShowsFullDuration() {
        let (model, _, _, _) = makeModel()
        #expect(model.formattedRemaining == "25:00")
    }

    @Test func roundsUpToWholeSeconds() {
        let (model, clock, _, _) = makeModel()
        model.start()
        clock.advance(0.4)
        model.tick()
        #expect(model.formattedRemaining == "25:00")
        clock.advance(0.7)
        model.tick()
        #expect(model.formattedRemaining == "24:59")
        clock.advance(1498.5)
        model.tick()
        #expect(model.formattedRemaining == "00:01")
    }

    @Test func showsHoursAboveAnHour() {
        var settings = PomodoroSettings()
        settings.focusMinutes = 65
        let (model, _, _, _) = makeModel(settings: settings)
        #expect(model.formattedRemaining == "1:05:00")
    }

    @Test func exactlyOneHour() {
        var settings = PomodoroSettings()
        settings.focusMinutes = 60
        let (model, _, _, _) = makeModel(settings: settings)
        #expect(model.formattedRemaining == "1:00:00")
    }

    @Test func kindTitles() {
        #expect(SessionKind.focus.title == "Focus")
        #expect(SessionKind.shortBreak.title == "Short Break")
        #expect(SessionKind.longBreak.title == "Long Break")
    }

    @Test func previewRunningState() {
        let model = PomodoroModel.preview(runState: .running, kind: .focus, progress: 0.35)
        #expect(model.runState == .running)
        #expect(model.kind == .focus)
        #expect(abs(model.progress - 0.35) < 0.0001)
        model.tick()
        #expect(abs(model.progress - 0.35) < 0.0001)
    }

    @Test func previewPausedAndIdle() {
        let paused = PomodoroModel.preview(runState: .paused, kind: .shortBreak, progress: 0.5)
        #expect(paused.runState == .paused)
        #expect(paused.kind == .shortBreak)
        #expect(abs(paused.progress - 0.5) < 0.0001)
        let idle = PomodoroModel.preview(runState: .idle, kind: .longBreak, progress: 0.9)
        #expect(idle.runState == .idle)
        #expect(idle.progress == 0)
        #expect(idle.remaining == 900)
    }

    @Test func previewHistoryHasVariedSampleData() {
        let model = PomodoroModel.preview(sampleHistoryDays: 30)
        #expect(model.stats.focusSessionsToday > 0)
        #expect(model.stats.focusSecondsToday > 0)
        #expect(model.stats.currentStreakDays >= 1)
        let days = model.stats.dailyFocus(lastDays: 30)
        #expect(Set(days.map(\.sessions)).count > 3)
        #expect(days.contains { $0.sessions == 0 })
        #expect(model.history.contains { !$0.completed })
        #expect(model.history.contains { $0.kind == .shortBreak })
        #expect(model.history.contains { $0.kind == .longBreak })
        #expect(model.history.map(\.endedAt) == model.history.map(\.endedAt).sorted(by: >))
    }

    @Test func previewIsDeterministic() {
        let a = PomodoroModel.preview().stats.dailyFocus(lastDays: 30).map(\.sessions)
        let b = PomodoroModel.preview().stats.dailyFocus(lastDays: 30).map(\.sessions)
        #expect(a == b)
        let kindsA = PomodoroModel.preview().history.map(\.kind)
        let kindsB = PomodoroModel.preview().history.map(\.kind)
        #expect(kindsA == kindsB)
    }

    @Test func previewRespectsDayCount() {
        let model = PomodoroModel.preview(sampleHistoryDays: 7)
        let oldest = model.history.last?.endedAt ?? Date()
        #expect(Date().timeIntervalSince(oldest) < 7 * 86_400)
        #expect(PomodoroModel.preview(sampleHistoryDays: 0).history.isEmpty)
    }

    @Test func previewLongBreakHasEmptyCycle() {
        let model = PomodoroModel.preview(runState: .running, kind: .longBreak, progress: 0.4)
        #expect(model.completedFocusInCycle == 0)
        #expect(PomodoroModel.preview(kind: .focus).completedFocusInCycle == 2)
    }

    @Test func shortDurationFormats() {
        #expect(shortDuration(0) == "0m")
        #expect(shortDuration(59) == "0m")
        #expect(shortDuration(60) == "1m")
        #expect(shortDuration(2700) == "45m")
        #expect(shortDuration(3599) == "59m")
        #expect(shortDuration(3600) == "1h")
        #expect(shortDuration(3660) == "1h 1m")
        #expect(shortDuration(9000) == "2h 30m")
        #expect(shortDuration(-30) == "0m")
    }
}
