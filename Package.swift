// swift-tools-version:6.2
import PackageDescription

let features = ["TimerFeature", "MenuBarFeature", "HistoryFeature", "SettingsFeature"]

let package = Package(
    name: "Pomodoro",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "PomodoroCore"),
        .target(name: "PomodoroUI", dependencies: ["PomodoroCore"]),
        .target(name: "AppServices", dependencies: ["PomodoroCore"]),
        .target(name: "TimerFeature", dependencies: ["PomodoroCore", "PomodoroUI"]),
        .target(name: "MenuBarFeature", dependencies: ["PomodoroCore", "PomodoroUI"]),
        .target(name: "HistoryFeature", dependencies: ["PomodoroCore", "PomodoroUI"]),
        .target(name: "SettingsFeature", dependencies: ["PomodoroCore", "PomodoroUI", "AppServices"]),
        .executableTarget(
            name: "Pomodoro",
            dependencies: ["PomodoroCore", "PomodoroUI", "AppServices"] + features.map { .target(name: $0) }
        ),
        .testTarget(name: "PomodoroCoreTests", dependencies: ["PomodoroCore"]),
    ]
)
