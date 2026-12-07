import Foundation
import Testing
@testable import PomodoroCore

@Suite struct SettingsTests {
    @Test func defaults() {
        let settings = PomodoroSettings()
        #expect(settings.focusMinutes == 25)
        #expect(settings.shortBreakMinutes == 5)
        #expect(settings.longBreakMinutes == 15)
        #expect(settings.sessionsBeforeLongBreak == 4)
        #expect(settings.dailyGoal == 8)
        #expect(!settings.autoStartBreaks)
        #expect(!settings.autoStartFocus)
        #expect(settings.soundEnabled)
        #expect(settings.notificationsEnabled)
        #expect(settings.showTimeInMenuBar)
    }

    @Test func durations() {
        var settings = PomodoroSettings()
        settings.focusMinutes = 50
        #expect(settings.duration(for: .focus) == 3000)
        #expect(settings.duration(for: .shortBreak) == 300)
        #expect(settings.duration(for: .longBreak) == 900)
    }

    @Test func clampsWhenSet() {
        var settings = PomodoroSettings()
        settings.focusMinutes = 0
        settings.shortBreakMinutes = 999
        settings.longBreakMinutes = -4
        settings.sessionsBeforeLongBreak = 1
        settings.dailyGoal = 100
        #expect(settings.focusMinutes == 1)
        #expect(settings.shortBreakMinutes == 60)
        #expect(settings.longBreakMinutes == 1)
        #expect(settings.sessionsBeforeLongBreak == 2)
        #expect(settings.dailyGoal == 20)
        settings.focusMinutes = 500
        settings.sessionsBeforeLongBreak = 50
        #expect(settings.focusMinutes == 120)
        #expect(settings.sessionsBeforeLongBreak == 8)
    }

    @Test func clampsWhenDecoded() throws {
        let json = #"{"focusMinutes":9999,"shortBreakMinutes":0,"longBreakMinutes":500,"sessionsBeforeLongBreak":1,"dailyGoal":-3}"#
        let settings = try JSONDecoder().decode(PomodoroSettings.self, from: Data(json.utf8))
        #expect(settings.focusMinutes == 120)
        #expect(settings.shortBreakMinutes == 1)
        #expect(settings.longBreakMinutes == 90)
        #expect(settings.sessionsBeforeLongBreak == 2)
        #expect(settings.dailyGoal == 1)
    }

    @Test func toleratesMissingKeys() throws {
        let json = #"{"focusMinutes":40,"autoStartFocus":true}"#
        let settings = try JSONDecoder().decode(PomodoroSettings.self, from: Data(json.utf8))
        var expected = PomodoroSettings()
        expected.focusMinutes = 40
        expected.autoStartFocus = true
        #expect(settings == expected)
    }

    @Test func toleratesEmptyObject() throws {
        let settings = try JSONDecoder().decode(PomodoroSettings.self, from: Data("{}".utf8))
        #expect(settings == PomodoroSettings())
    }

    @Test func codableRoundTrip() throws {
        var settings = PomodoroSettings()
        settings.focusMinutes = 30
        settings.autoStartBreaks = true
        settings.soundEnabled = false
        settings.dailyGoal = 12
        let data = try JSONEncoder().encode(settings)
        #expect(try JSONDecoder().decode(PomodoroSettings.self, from: data) == settings)
    }

    @Test func userDefaultsStoreRoundTrip() throws {
        let suite = "pomodoro-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = SettingsStore(defaults: defaults, key: "settings")
        #expect(store.load() == PomodoroSettings())
        var settings = PomodoroSettings()
        settings.longBreakMinutes = 20
        settings.showTimeInMenuBar = false
        store.save(settings)
        #expect(SettingsStore(defaults: defaults, key: "settings").load() == settings)
    }

    @Test func userDefaultsStoreIgnoresCorruptData() throws {
        let suite = "pomodoro-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(Data("not json".utf8), forKey: "settings")
        #expect(SettingsStore(defaults: defaults, key: "settings").load() == PomodoroSettings())
    }

    @Test func inMemoryStoreRoundTrip() {
        let store = SettingsStore.inMemory()
        var settings = PomodoroSettings()
        settings.focusMinutes = 45
        store.save(settings)
        #expect(store.load() == settings)
    }
}
