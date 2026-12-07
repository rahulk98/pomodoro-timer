import Foundation
@testable import PomodoroCore

final class TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var current: Date

    init(_ date: Date = Date(timeIntervalSince1970: 1_800_000_000)) {
        current = date
    }

    var date: Date {
        lock.lock()
        defer { lock.unlock() }
        return current
    }

    func advance(_ seconds: TimeInterval) {
        lock.lock()
        current = current.addingTimeInterval(seconds)
        lock.unlock()
    }

    var now: @Sendable () -> Date {
        { [self] in date }
    }
}

let utcCalendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

func utcDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0) -> Date {
    utcCalendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
}

func focusRecord(endedAt: Date, completed: Bool = true, elapsed: TimeInterval = 1500) -> SessionRecord {
    SessionRecord(
        kind: .focus,
        startedAt: endedAt.addingTimeInterval(-elapsed),
        endedAt: endedAt,
        plannedDuration: 1500,
        elapsed: elapsed,
        completed: completed
    )
}

@MainActor
func makeModel(
    settings: PomodoroSettings = PomodoroSettings(),
    records: [SessionRecord] = [],
    clock: TestClock = TestClock()
) -> (model: PomodoroModel, clock: TestClock, historyStore: HistoryStore, settingsStore: SettingsStore) {
    let settingsStore = SettingsStore.inMemory(settings)
    let historyStore = HistoryStore.inMemory(records)
    let model = PomodoroModel(settingsStore: settingsStore, historyStore: historyStore, now: clock.now, autoTick: false)
    return (model, clock, historyStore, settingsStore)
}

func temporaryDirectory() -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("pomodoro-tests-\(UUID().uuidString)", isDirectory: true)
    try! FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

final class Flag: @unchecked Sendable {
    private let lock = NSLock()
    private var raised = false

    var isRaised: Bool {
        lock.lock()
        defer { lock.unlock() }
        return raised
    }

    func raise() {
        lock.lock()
        raised = true
        lock.unlock()
    }
}
