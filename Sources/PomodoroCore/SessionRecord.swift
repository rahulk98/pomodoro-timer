import Foundation

public struct SessionRecord: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let kind: SessionKind
    public let startedAt: Date
    public let endedAt: Date
    public let plannedDuration: TimeInterval
    public let elapsed: TimeInterval
    public let completed: Bool

    public init(
        id: UUID = UUID(),
        kind: SessionKind,
        startedAt: Date,
        endedAt: Date,
        plannedDuration: TimeInterval,
        elapsed: TimeInterval,
        completed: Bool
    ) {
        self.id = id
        self.kind = kind
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.plannedDuration = plannedDuration
        self.elapsed = elapsed
        self.completed = completed
    }
}
