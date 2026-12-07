import Foundation

public final class SettingsStore {
    private let defaults: UserDefaults?
    private let key: String
    private var memorySettings: PomodoroSettings

    public init(defaults: UserDefaults = .standard, key: String = "PomodoroSettings") {
        self.defaults = defaults
        self.key = key
        self.memorySettings = PomodoroSettings()
    }

    private init(memorySettings: PomodoroSettings) {
        self.defaults = nil
        self.key = ""
        self.memorySettings = memorySettings
    }

    public static func inMemory(_ settings: PomodoroSettings = PomodoroSettings()) -> SettingsStore {
        SettingsStore(memorySettings: settings)
    }

    public func load() -> PomodoroSettings {
        guard let defaults else { return memorySettings }
        guard let data = defaults.data(forKey: key) else { return PomodoroSettings() }
        return (try? JSONDecoder().decode(PomodoroSettings.self, from: data)) ?? PomodoroSettings()
    }

    public func save(_ settings: PomodoroSettings) {
        guard let defaults else {
            memorySettings = settings
            return
        }
        guard let data = try? JSONEncoder().encode(settings) else { return }
        defaults.set(data, forKey: key)
    }
}
