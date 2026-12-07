import PomodoroCore
import SwiftUI

struct TimerCommands: Commands {
    let model: PomodoroModel

    var body: some Commands {
        CommandMenu("Timer") {
            Button(model.runState == .running ? "Pause" : "Start") { model.toggle() }
                .keyboardShortcut(.return, modifiers: .command)
            Button("Reset") { model.reset() }
                .keyboardShortcut("r", modifiers: .command)
                .disabled(model.runState == .idle)
            Button("Skip") { model.skip() }
                .keyboardShortcut(.rightArrow, modifiers: .command)
            Divider()
            ForEach(Array(SessionKind.allCases.enumerated()), id: \.element) { index, kind in
                Button(kind.title) { model.select(kind) }
                    .keyboardShortcut(KeyEquivalent(Character(String(index + 1))), modifiers: .command)
            }
        }
    }
}
