import Foundation

public final class HistoryStore {
    private let fileURL: URL?
    private var memoryRecords: [SessionRecord]

    public init(fileURL: URL) {
        self.fileURL = fileURL
        self.memoryRecords = []
    }

    private init(memoryRecords: [SessionRecord]) {
        self.fileURL = nil
        self.memoryRecords = memoryRecords
    }

    public static func inMemory(_ records: [SessionRecord] = []) -> HistoryStore {
        HistoryStore(memoryRecords: records)
    }

    public func load() -> [SessionRecord] {
        guard let fileURL else { return memoryRecords }
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        if let data = try? Data(contentsOf: fileURL),
           let records = try? JSONDecoder().decode([SessionRecord].self, from: data) {
            return records
        }
        let aside = fileURL.deletingLastPathComponent().appendingPathComponent("history.corrupt.json")
        try? FileManager.default.removeItem(at: aside)
        try? FileManager.default.moveItem(at: fileURL, to: aside)
        return []
    }

    public func save(_ records: [SessionRecord]) {
        guard let fileURL else {
            memoryRecords = records
            return
        }
        try? FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        guard let data = try? JSONEncoder().encode(records) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
