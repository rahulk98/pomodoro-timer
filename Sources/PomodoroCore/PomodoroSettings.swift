import Foundation

public struct PomodoroSettings: Codable, Equatable, Sendable {
    public static let focusRange = 1...120
    public static let shortBreakRange = 1...60
    public static let longBreakRange = 1...90
    public static let sessionsRange = 2...8
    public static let dailyGoalRange = 1...20

    public var focusMinutes = 25 { didSet { focusMinutes = Self.clamp(focusMinutes, Self.focusRange) } }
    public var shortBreakMinutes = 5 { didSet { shortBreakMinutes = Self.clamp(shortBreakMinutes, Self.shortBreakRange) } }
    public var longBreakMinutes = 15 { didSet { longBreakMinutes = Self.clamp(longBreakMinutes, Self.longBreakRange) } }
    public var sessionsBeforeLongBreak = 4 { didSet { sessionsBeforeLongBreak = Self.clamp(sessionsBeforeLongBreak, Self.sessionsRange) } }
    public var autoStartBreaks = false
    public var autoStartFocus = false
    public var soundEnabled = true
    public var notificationsEnabled = true
    public var showTimeInMenuBar = true
    public var dailyGoal = 8 { didSet { dailyGoal = Self.clamp(dailyGoal, Self.dailyGoalRange) } }

    public init() {}

    public func duration(for kind: SessionKind) -> TimeInterval {
        switch kind {
        case .focus: TimeInterval(focusMinutes * 60)
        case .shortBreak: TimeInterval(shortBreakMinutes * 60)
        case .longBreak: TimeInterval(longBreakMinutes * 60)
        }
    }

    private static func clamp(_ value: Int, _ range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }

    private enum CodingKeys: String, CodingKey {
        case focusMinutes, shortBreakMinutes, longBreakMinutes, sessionsBeforeLongBreak
        case autoStartBreaks, autoStartFocus, soundEnabled, notificationsEnabled
        case showTimeInMenuBar, dailyGoal
    }

    public init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        focusMinutes = Self.clamp(try c.decodeIfPresent(Int.self, forKey: .focusMinutes) ?? focusMinutes, Self.focusRange)
        shortBreakMinutes = Self.clamp(try c.decodeIfPresent(Int.self, forKey: .shortBreakMinutes) ?? shortBreakMinutes, Self.shortBreakRange)
        longBreakMinutes = Self.clamp(try c.decodeIfPresent(Int.self, forKey: .longBreakMinutes) ?? longBreakMinutes, Self.longBreakRange)
        sessionsBeforeLongBreak = Self.clamp(try c.decodeIfPresent(Int.self, forKey: .sessionsBeforeLongBreak) ?? sessionsBeforeLongBreak, Self.sessionsRange)
        autoStartBreaks = try c.decodeIfPresent(Bool.self, forKey: .autoStartBreaks) ?? autoStartBreaks
        autoStartFocus = try c.decodeIfPresent(Bool.self, forKey: .autoStartFocus) ?? autoStartFocus
        soundEnabled = try c.decodeIfPresent(Bool.self, forKey: .soundEnabled) ?? soundEnabled
        notificationsEnabled = try c.decodeIfPresent(Bool.self, forKey: .notificationsEnabled) ?? notificationsEnabled
        showTimeInMenuBar = try c.decodeIfPresent(Bool.self, forKey: .showTimeInMenuBar) ?? showTimeInMenuBar
        dailyGoal = Self.clamp(try c.decodeIfPresent(Int.self, forKey: .dailyGoal) ?? dailyGoal, Self.dailyGoalRange)
    }
}
