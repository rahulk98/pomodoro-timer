import Foundation
import Testing
@testable import PomodoroCore

@MainActor @Suite struct ModelTests {
    @Test func initialState() {
        let (model, _, _, _) = makeModel()
        #expect(model.kind == .focus)
        #expect(model.runState == .idle)
        #expect(model.remaining == 1500)
        #expect(model.totalDuration == 1500)
        #expect(model.progress == 0)
        #expect(model.completedFocusInCycle == 0)
        #expect(model.history.isEmpty)
    }

    @Test func startPauseResume() {
        let (model, clock, _, _) = makeModel()
        model.start()
        #expect(model.runState == .running)
        clock.advance(100)
        model.tick()
        #expect(model.remaining == 1400)
        model.pause()
        #expect(model.runState == .paused)
        clock.advance(500)
        model.tick()
        #expect(model.remaining == 1400)
        model.start()
        #expect(model.runState == .running)
        clock.advance(50)
        model.tick()
        #expect(model.remaining == 1350)
    }

    @Test func startWhileRunningIsNoOp() {
        let (model, clock, _, _) = makeModel()
        model.start()
        clock.advance(10)
        model.start()
        clock.advance(10)
        model.tick()
        #expect(model.remaining == 1480)
    }

    @Test func pauseWhileIdleIsNoOp() {
        let (model, _, _, _) = makeModel()
        model.pause()
        #expect(model.runState == .idle)
    }

    @Test func toggleCycles() {
        let (model, _, _, _) = makeModel()
        model.toggle()
        #expect(model.runState == .running)
        model.toggle()
        #expect(model.runState == .paused)
        model.toggle()
        #expect(model.runState == .running)
    }

    @Test func progressTracksElapsed() {
        let (model, clock, _, _) = makeModel()
        model.start()
        clock.advance(375)
        model.tick()
        #expect(model.progress == 0.25)
    }

    @Test func pauseCapturesElapsedWithoutTick() {
        let (model, clock, _, _) = makeModel()
        model.start()
        clock.advance(60)
        model.pause()
        #expect(model.remaining == 1440)
    }

    @Test func resetImmediatelyRecordsNothing() {
        let (model, _, _, _) = makeModel()
        model.start()
        model.reset()
        #expect(model.runState == .idle)
        #expect(model.history.isEmpty)
        #expect(model.remaining == 1500)
    }

    @Test func resetAfterElapsedRecordsIncomplete() throws {
        let (model, clock, historyStore, _) = makeModel()
        let start = clock.date
        model.start()
        clock.advance(300)
        model.reset()
        let record = try #require(model.history.first)
        #expect(model.history.count == 1)
        #expect(!record.completed)
        #expect(record.kind == .focus)
        #expect(record.elapsed == 300)
        #expect(record.plannedDuration == 1500)
        #expect(record.startedAt == start)
        #expect(record.endedAt == clock.date)
        #expect(model.runState == .idle)
        #expect(model.remaining == 1500)
        #expect(historyStore.load() == model.history)
    }

    @Test func resetFromPausedRecordsElapsedBeforePause() throws {
        let (model, clock, _, _) = makeModel()
        model.start()
        clock.advance(200)
        model.pause()
        clock.advance(1000)
        model.reset()
        #expect(try #require(model.history.first).elapsed == 200)
    }

    @Test func resetWhileIdleRecordsNothing() {
        let (model, _, _, _) = makeModel()
        model.reset()
        #expect(model.history.isEmpty)
    }

    @Test func skipAdvancesFocusToShortBreakWithoutCycleProgress() throws {
        let (model, clock, _, _) = makeModel()
        model.start()
        clock.advance(120)
        model.skip()
        #expect(model.kind == .shortBreak)
        #expect(model.runState == .idle)
        #expect(model.remaining == 300)
        #expect(model.completedFocusInCycle == 0)
        let record = try #require(model.history.first)
        #expect(!record.completed)
        #expect(record.elapsed == 120)
    }

    @Test func skipWithoutElapsedRecordsNothing() {
        let (model, _, _, _) = makeModel()
        model.skip()
        #expect(model.kind == .shortBreak)
        #expect(model.history.isEmpty)
    }

    @Test func skipBreakGoesToFocus() {
        let (model, _, _, _) = makeModel()
        model.select(.longBreak)
        model.skip()
        #expect(model.kind == .focus)
    }

    @Test func selectSwitchesKindAndResets() {
        let (model, _, _, _) = makeModel()
        model.select(.longBreak)
        #expect(model.kind == .longBreak)
        #expect(model.runState == .idle)
        #expect(model.remaining == 900)
        #expect(model.totalDuration == 900)
    }

    @Test func selectWhileRunningRecordsIncompleteAndGoesIdle() throws {
        let (model, clock, _, _) = makeModel()
        model.start()
        clock.advance(60)
        model.select(.shortBreak)
        #expect(model.runState == .idle)
        #expect(model.kind == .shortBreak)
        let record = try #require(model.history.first)
        #expect(record.kind == .focus)
        #expect(record.elapsed == 60)
        #expect(!record.completed)
    }

    @Test func finishAtExactEnd() throws {
        let (model, clock, historyStore, _) = makeModel()
        var finished: [(SessionRecord, SessionKind)] = []
        model.onSessionFinished = { finished.append(($0, $1)) }
        let start = clock.date
        model.start()
        clock.advance(1500)
        model.tick()
        let record = try #require(model.history.first)
        #expect(record.completed)
        #expect(record.elapsed == 1500)
        #expect(record.startedAt == start)
        #expect(record.endedAt == start.addingTimeInterval(1500))
        #expect(model.kind == .shortBreak)
        #expect(model.runState == .idle)
        #expect(model.remaining == 300)
        #expect(model.completedFocusInCycle == 1)
        #expect(finished.count == 1)
        #expect(finished[0].0 == record)
        #expect(finished[0].1 == .shortBreak)
        #expect(historyStore.load() == model.history)
    }

    @Test func finishAfterSleepUsesEndDate() throws {
        let (model, clock, _, _) = makeModel()
        let start = clock.date
        model.start()
        clock.advance(10_000)
        model.tick()
        let record = try #require(model.history.first)
        #expect(record.completed)
        #expect(record.elapsed == 1500)
        #expect(record.endedAt == start.addingTimeInterval(1500))
        #expect(model.history.count == 1)
        model.tick()
        #expect(model.history.count == 1)
    }

    @Test func tickBeforeEndDoesNotFinish() {
        let (model, clock, _, _) = makeModel()
        model.start()
        clock.advance(1499)
        model.tick()
        #expect(model.history.isEmpty)
        #expect(model.remaining == 1)
        #expect(model.formattedRemaining == "00:01")
    }

    @Test func tickWhileNotRunningDoesNothing() {
        let (model, clock, _, _) = makeModel()
        clock.advance(5000)
        model.tick()
        #expect(model.history.isEmpty)
        #expect(model.remaining == 1500)
    }

    @Test func breakFinishReturnsToFocus() {
        let (model, clock, _, _) = makeModel()
        var next: SessionKind?
        model.onSessionFinished = { _, kind in next = kind }
        model.select(.shortBreak)
        model.start()
        clock.advance(300)
        model.tick()
        #expect(model.kind == .focus)
        #expect(next == .focus)
        #expect(model.completedFocusInCycle == 0)
    }

    private func finishCurrent(_ model: PomodoroModel, _ clock: TestClock) {
        model.start()
        clock.advance(model.totalDuration)
        model.tick()
    }

    @Test func cycleReachesLongBreakThenResets() {
        let (model, clock, _, _) = makeModel()
        var kinds: [SessionKind] = []
        for _ in 0..<4 {
            kinds.append(model.kind)
            finishCurrent(model, clock)
            kinds.append(model.kind)
            #expect(model.completedFocusInCycle < model.settings.sessionsBeforeLongBreak)
            if model.kind != .longBreak { finishCurrent(model, clock) }
        }
        #expect(kinds == [.focus, .shortBreak, .focus, .shortBreak, .focus, .shortBreak, .focus, .longBreak])
        #expect(model.kind == .longBreak)
        #expect(model.completedFocusInCycle == 0)
        finishCurrent(model, clock)
        #expect(model.kind == .focus)
        finishCurrent(model, clock)
        #expect(model.kind == .shortBreak)
        #expect(model.completedFocusInCycle == 1)
    }

    @Test func customCycleLength() {
        var settings = PomodoroSettings()
        settings.sessionsBeforeLongBreak = 2
        let (model, clock, _, _) = makeModel(settings: settings)
        finishCurrent(model, clock)
        #expect(model.kind == .shortBreak)
        finishCurrent(model, clock)
        finishCurrent(model, clock)
        #expect(model.kind == .longBreak)
    }

    @Test func autoStartBreaks() {
        var settings = PomodoroSettings()
        settings.autoStartBreaks = true
        let (model, clock, _, _) = makeModel(settings: settings)
        finishCurrent(model, clock)
        #expect(model.kind == .shortBreak)
        #expect(model.runState == .running)
        clock.advance(100)
        model.tick()
        #expect(model.remaining == 200)
        finishCurrent(model, clock)
        #expect(model.kind == .focus)
        #expect(model.runState == .idle)
    }

    @Test func autoStartFocus() {
        var settings = PomodoroSettings()
        settings.autoStartFocus = true
        let (model, clock, _, _) = makeModel(settings: settings)
        finishCurrent(model, clock)
        #expect(model.runState == .idle)
        finishCurrent(model, clock)
        #expect(model.kind == .focus)
        #expect(model.runState == .running)
    }

    @Test func autoStartedSessionRecordsStartAtFinishTime() throws {
        var settings = PomodoroSettings()
        settings.autoStartBreaks = true
        let (model, clock, _, _) = makeModel(settings: settings)
        finishCurrent(model, clock)
        let breakStart = clock.date
        clock.advance(60)
        model.reset()
        #expect(model.history.isEmpty == false)
        let record = try #require(model.history.first)
        #expect(record.kind == .shortBreak)
        #expect(record.startedAt == breakStart)
        #expect(record.elapsed == 60)
    }

    @Test func historyIsNewestFirst() {
        let (model, clock, _, _) = makeModel()
        finishCurrent(model, clock)
        finishCurrent(model, clock)
        finishCurrent(model, clock)
        #expect(model.history.count == 3)
        #expect(model.history.map(\.endedAt) == model.history.map(\.endedAt).sorted(by: >))
        #expect(model.history.map(\.kind) == [.focus, .shortBreak, .focus])
    }

    @Test func loadedHistoryIsSortedNewestFirst() {
        let older = focusRecord(endedAt: Date(timeIntervalSince1970: 1_000))
        let newer = focusRecord(endedAt: Date(timeIntervalSince1970: 2_000))
        let (model, _, _, _) = makeModel(records: [older, newer])
        #expect(model.history == [newer, older])
    }

    @Test func deleteAndClearPersist() {
        let a = focusRecord(endedAt: Date(timeIntervalSince1970: 1_000))
        let b = focusRecord(endedAt: Date(timeIntervalSince1970: 2_000))
        let (model, _, historyStore, _) = makeModel(records: [a, b])
        model.deleteRecord(id: b.id)
        #expect(model.history == [a])
        #expect(historyStore.load() == [a])
        model.deleteRecord(id: UUID())
        #expect(model.history == [a])
        model.clearHistory()
        #expect(model.history.isEmpty)
        #expect(historyStore.load().isEmpty)
    }

    @Test func settingsChangeWhileIdleRefreshesRemaining() {
        let (model, _, _, settingsStore) = makeModel()
        model.settings.focusMinutes = 50
        #expect(model.remaining == 3000)
        #expect(model.totalDuration == 3000)
        #expect(settingsStore.load().focusMinutes == 50)
    }

    @Test func settingsChangeForOtherKindWhileIdleKeepsCurrentKind() {
        let (model, _, _, _) = makeModel()
        model.settings.shortBreakMinutes = 10
        #expect(model.remaining == 1500)
        model.select(.shortBreak)
        #expect(model.remaining == 600)
    }

    @Test func settingsChangeWhileRunningKeepsPlannedDuration() {
        let (model, clock, _, _) = makeModel()
        model.start()
        clock.advance(100)
        model.settings.focusMinutes = 50
        model.tick()
        #expect(model.totalDuration == 1500)
        #expect(model.remaining == 1400)
        clock.advance(1400)
        model.tick()
        #expect(model.history.first?.plannedDuration == 1500)
        #expect(model.remaining == 300)
    }

    @Test func settingsChangeWhilePausedKeepsPlannedDuration() {
        let (model, clock, _, _) = makeModel()
        model.start()
        clock.advance(100)
        model.pause()
        model.settings.focusMinutes = 50
        #expect(model.totalDuration == 1500)
        #expect(model.remaining == 1400)
    }

    @Test func settingsAreClampedThroughModel() {
        let (model, _, _, settingsStore) = makeModel()
        model.settings.focusMinutes = 9999
        #expect(model.settings.focusMinutes == 120)
        #expect(settingsStore.load().focusMinutes == 120)
        #expect(model.remaining == 7200)
    }

    @Test func loadsPersistedSettings() {
        var settings = PomodoroSettings()
        settings.focusMinutes = 40
        let (model, _, _, _) = makeModel(settings: settings)
        #expect(model.remaining == 2400)
    }

    @Test func loweringCycleLengthKeepsCycleCountInRange() {
        var settings = PomodoroSettings()
        settings.sessionsBeforeLongBreak = 8
        let (model, clock, _, _) = makeModel(settings: settings)
        for _ in 0..<3 {
            finishCurrent(model, clock)
            finishCurrent(model, clock)
        }
        #expect(model.completedFocusInCycle == 3)
        model.settings.sessionsBeforeLongBreak = 2
        #expect(model.completedFocusInCycle == 1)
    }

    @Test func statsReflectHistory() {
        let (model, clock, _, _) = makeModel()
        finishCurrent(model, clock)
        #expect(model.stats.totalFocusSessions == 1)
    }

    @Test func autoTickModelFinishesFromRunLoop() async throws {
        let settingsStore = SettingsStore.inMemory()
        let historyStore = HistoryStore.inMemory()
        let clock = TestClock()
        let model = PomodoroModel(settingsStore: settingsStore, historyStore: historyStore, now: clock.now, autoTick: true)
        model.start()
        clock.advance(2000)
        try await Task.sleep(for: .milliseconds(800))
        #expect(model.history.count == 1)
        #expect(model.kind == .shortBreak)
    }

    @Test func subSecondTicksDoNotInvalidateRemaining() {
        let (model, clock, _, _) = makeModel()
        model.start()
        let changed = Flag()
        withObservationTracking { _ = model.remaining } onChange: { changed.raise() }
        clock.advance(0.25)
        model.tick()
        clock.advance(0.25)
        model.tick()
        #expect(!changed.isRaised)
        clock.advance(1)
        model.tick()
        #expect(changed.isRaised)
        #expect(model.formattedRemaining == "24:59")
    }

    @Test func statsStayCurrentWithHistory() {
        let (model, clock, _, _) = makeModel()
        #expect(model.stats.totalFocusSessions == 0)
        finishCurrent(model, clock)
        #expect(model.stats.totalFocusSessions == 1)
        let id = model.history[0].id
        model.deleteRecord(id: id)
        #expect(model.stats.totalFocusSessions == 0)
        for _ in 0..<4 { finishCurrent(model, clock) }
        #expect(model.stats.totalFocusSessions == 2)
        model.clearHistory()
        #expect(model.stats.totalFocusSessions == 0)
    }

    @Test func statsAreObservable() {
        let (model, clock, _, _) = makeModel()
        let changed = Flag()
        withObservationTracking { _ = model.stats } onChange: { changed.raise() }
        finishCurrent(model, clock)
        #expect(changed.isRaised)
    }

    @Test func statsRefreshWhenTheDayChanges() {
        let clock = TestClock()
        let (model, _, _, _) = makeModel(records: [focusRecord(endedAt: clock.date)], clock: clock)
        #expect(model.stats.focusSessionsToday == 1)
        clock.advance(3 * 86_400)
        #expect(model.stats.focusSessionsToday == 1)
        model.refreshStats()
        #expect(model.stats.focusSessionsToday == 0)
        #expect(model.stats.totalFocusSessions == 1)
    }

    @Test(arguments: ["pause", "reset", "skip", "select"])
    func actionsAfterExpiryRecordCompletedSession(action: String) throws {
        let (model, clock, _, _) = makeModel()
        var finished: [(SessionRecord, SessionKind)] = []
        model.onSessionFinished = { finished.append(($0, $1)) }
        model.start()
        clock.advance(5000)
        switch action {
        case "pause": model.pause()
        case "reset": model.reset()
        case "skip": model.skip()
        default: model.select(.longBreak)
        }
        let record = try #require(model.history.first)
        #expect(model.history.count == 1)
        #expect(record.completed)
        #expect(record.elapsed == 1500)
        #expect(finished.count == 1)
        #expect(model.kind == .shortBreak)
        #expect(model.runState == .idle)
        #expect(model.completedFocusInCycle == 1)
    }
}
