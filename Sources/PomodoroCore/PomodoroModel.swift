import Foundation
import Observation

@MainActor @Observable
public final class PomodoroModel {
    public enum RunState: Sendable { case idle, running, paused }

    public private(set) var kind: SessionKind = .focus
    public private(set) var runState: RunState = .idle
    public private(set) var remaining: TimeInterval
    public private(set) var completedFocusInCycle = 0
    public private(set) var history: [SessionRecord] {
        didSet { refreshStats() }
    }
    public private(set) var stats: HistoryStats
    public var settings: PomodoroSettings {
        didSet { settingsChanged() }
    }
    public var onSessionFinished: ((SessionRecord, SessionKind) -> Void)?

    @ObservationIgnored private let settingsStore: SettingsStore
    @ObservationIgnored private let historyStore: HistoryStore
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private let autoTick: Bool
    @ObservationIgnored private var plannedDuration: TimeInterval
    @ObservationIgnored private var endDate: Date?
    @ObservationIgnored private var sessionStartedAt: Date?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private nonisolated(unsafe) var clockObservers: [NSObjectProtocol] = []

    public var totalDuration: TimeInterval { plannedDuration }

    public var progress: Double {
        guard plannedDuration > 0 else { return 0 }
        return min(max(1 - remaining / plannedDuration, 0), 1)
    }

    public var formattedRemaining: String {
        let seconds = max(Int(remaining.rounded(.up)), 0)
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let rest = seconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, rest)
        }
        return String(format: "%02d:%02d", minutes, rest)
    }

    public init(
        settingsStore: SettingsStore,
        historyStore: HistoryStore,
        now: @escaping @Sendable () -> Date = { Date() },
        autoTick: Bool = true
    ) {
        let settings = settingsStore.load()
        self.settingsStore = settingsStore
        self.historyStore = historyStore
        self.now = now
        self.autoTick = autoTick
        self.settings = settings
        let history = historyStore.load().sorted { $0.endedAt > $1.endedAt }
        self.history = history
        self.stats = HistoryStats(records: history, now: now())
        self.plannedDuration = settings.duration(for: .focus)
        self.remaining = settings.duration(for: .focus)
        if autoTick { observeClockChanges() }
    }

    deinit {
        clockObservers.forEach(NotificationCenter.default.removeObserver)
    }

    public static func live() -> PomodoroModel {
        let directory = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Pomodoro", isDirectory: true)
        return PomodoroModel(
            settingsStore: SettingsStore(defaults: .standard),
            historyStore: HistoryStore(fileURL: directory.appendingPathComponent("history.json"))
        )
    }

    public static func preview(
        runState: RunState = .running,
        kind: SessionKind = .focus,
        progress: Double = 0.35,
        sampleHistoryDays: Int = 30
    ) -> PomodoroModel {
        let reference = Date()
        let model = PomodoroModel(
            settingsStore: .inMemory(),
            historyStore: .inMemory(SampleHistory.records(days: sampleHistoryDays, reference: reference)),
            now: { reference },
            autoTick: false
        )
        model.place(runState: runState, kind: kind, progress: progress, reference: reference)
        return model
    }

    public func start() {
        switch runState {
        case .running:
            return
        case .idle:
            sessionStartedAt = now()
            endDate = now().addingTimeInterval(remaining)
        case .paused:
            endDate = now().addingTimeInterval(remaining)
        }
        enter(.running)
    }

    public func pause() {
        if finishIfExpired() { return }
        guard runState == .running else { return }
        refreshRemaining()
        endDate = nil
        enter(.paused)
    }

    public func toggle() {
        if runState == .running { pause() } else { start() }
    }

    public func reset() {
        if finishIfExpired() { return }
        recordIncompleteIfStarted()
        beginIdle(kind: kind)
    }

    public func skip() {
        if finishIfExpired() { return }
        recordIncompleteIfStarted()
        beginIdle(kind: nextKind(after: kind, advancingCycle: false))
    }

    public func select(_ kind: SessionKind) {
        if finishIfExpired() { return }
        recordIncompleteIfStarted()
        beginIdle(kind: kind)
    }

    public func tick() {
        _ = finishIfExpired()
    }

    public func deleteRecord(id: UUID) {
        history.removeAll { $0.id == id }
        historyStore.save(history)
    }

    public func clearHistory() {
        history = []
        historyStore.save(history)
    }

    func refreshStats() {
        stats = HistoryStats(records: history, now: now())
    }

    private func observeClockChanges() {
        clockObservers = [Notification.Name.NSCalendarDayChanged, .NSSystemClockDidChange].map { name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refreshStats() }
            }
        }
    }

    private func finishIfExpired() -> Bool {
        guard runState == .running, let endDate else { return false }
        let left = endDate.timeIntervalSince(now())
        if left <= 0 {
            remaining = 0
            finish()
            return true
        }
        let clamped = min(left, plannedDuration)
        if clamped.rounded(.up) != remaining.rounded(.up) { remaining = clamped }
        return false
    }

    private func refreshRemaining() {
        guard let endDate else { return }
        remaining = min(max(endDate.timeIntervalSince(now()), 0), plannedDuration)
    }

    private func enter(_ state: RunState) {
        runState = state
        updateTimer()
    }

    private func updateTimer() {
        timer?.invalidate()
        timer = nil
        guard autoTick, runState == .running else { return }
        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func beginIdle(kind: SessionKind) {
        self.kind = kind
        plannedDuration = settings.duration(for: kind)
        remaining = plannedDuration
        endDate = nil
        sessionStartedAt = nil
        enter(.idle)
    }

    private func recordIncompleteIfStarted() {
        guard runState != .idle else { return }
        if runState == .running { refreshRemaining() }
        let elapsed = plannedDuration - remaining
        guard elapsed > 0, let startedAt = sessionStartedAt else { return }
        append(SessionRecord(
            kind: kind,
            startedAt: startedAt,
            endedAt: now(),
            plannedDuration: plannedDuration,
            elapsed: elapsed,
            completed: false
        ))
    }

    private func finish() {
        let finishedKind = kind
        let record = SessionRecord(
            kind: finishedKind,
            startedAt: sessionStartedAt ?? endDate ?? now(),
            endedAt: endDate ?? now(),
            plannedDuration: plannedDuration,
            elapsed: plannedDuration,
            completed: true
        )
        append(record)
        let next = nextKind(after: finishedKind, advancingCycle: true)
        beginIdle(kind: next)
        let autoStart = next == .focus ? settings.autoStartFocus : settings.autoStartBreaks
        if autoStart { start() }
        onSessionFinished?(record, next)
    }

    private func nextKind(after finished: SessionKind, advancingCycle: Bool) -> SessionKind {
        guard finished == .focus else { return .focus }
        if advancingCycle { completedFocusInCycle += 1 }
        if completedFocusInCycle >= settings.sessionsBeforeLongBreak {
            completedFocusInCycle = 0
            return .longBreak
        }
        return .shortBreak
    }

    private func append(_ record: SessionRecord) {
        history.insert(record, at: 0)
        historyStore.save(history)
    }

    private func settingsChanged() {
        settingsStore.save(settings)
        completedFocusInCycle = min(completedFocusInCycle, settings.sessionsBeforeLongBreak - 1)
        if runState == .idle {
            plannedDuration = settings.duration(for: kind)
            remaining = plannedDuration
        }
    }

    func place(runState: RunState, kind: SessionKind, progress: Double, reference: Date) {
        self.kind = kind
        plannedDuration = settings.duration(for: kind)
        completedFocusInCycle = kind == .longBreak ? 0 : 2
        guard runState != .idle else {
            remaining = plannedDuration
            self.runState = .idle
            return
        }
        let clamped = min(max(progress, 0), 1)
        remaining = plannedDuration * (1 - clamped)
        sessionStartedAt = reference.addingTimeInterval(-plannedDuration * clamped)
        endDate = runState == .running ? reference.addingTimeInterval(remaining) : nil
        self.runState = runState
    }
}
