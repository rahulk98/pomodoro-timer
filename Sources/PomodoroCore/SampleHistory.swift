import Foundation

struct SampleHistory {
    private struct Generator {
        var state: UInt64 = 0x9E37_79B9_7F4A_7C15

        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }

        mutating func below(_ bound: Int) -> Int {
            Int(next() % UInt64(bound))
        }

        mutating func uuid() -> UUID {
            var high = next().bigEndian
            var low = next().bigEndian
            var bytes = [UInt8]()
            withUnsafeBytes(of: &high) { bytes.append(contentsOf: $0) }
            withUnsafeBytes(of: &low) { bytes.append(contentsOf: $0) }
            return UUID(uuid: (
                bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
            ))
        }
    }

    static func records(days: Int, reference: Date) -> [SessionRecord] {
        let calendar = Calendar.current
        let settings = PomodoroSettings()
        let startOfToday = calendar.startOfDay(for: reference)
        var generator = Generator()
        var records: [SessionRecord] = []

        for offset in 0..<max(days, 0) {
            if offset > 0 && (offset == 3 || offset % 11 == 0) { continue }
            let focusCount = offset == 0 ? 4 : 2 + generator.below(6)
            let dayStart = calendar.date(byAdding: .day, value: -offset, to: startOfToday)!
            var slots: [(SessionKind, Bool)] = []
            for index in 0..<focusCount {
                slots.append((.focus, generator.below(10) != 0))
                if index < focusCount - 1 || generator.below(2) == 0 {
                    let isLong = (index + 1) % settings.sessionsBeforeLongBreak == 0
                    slots.append((isLong ? .longBreak : .shortBreak, generator.below(8) != 0))
                }
            }
            for (index, slot) in slots.enumerated() {
                let planned = settings.duration(for: slot.0)
                let elapsed = slot.1 ? planned : planned * Double(2 + generator.below(6)) / 10
                let slotsLeft = Double(slots.count - index)
                let endedAt = offset == 0
                    ? max(startOfToday.addingTimeInterval(60), reference.addingTimeInterval(-slotsLeft * 1800))
                    : dayStart.addingTimeInterval(9 * 3600 + Double(index + 1) * 1800)
                records.append(SessionRecord(
                    id: generator.uuid(),
                    kind: slot.0,
                    startedAt: endedAt.addingTimeInterval(-elapsed),
                    endedAt: endedAt,
                    plannedDuration: planned,
                    elapsed: elapsed,
                    completed: slot.1
                ))
            }
        }
        return records.sorted { $0.endedAt > $1.endedAt }
    }
}
