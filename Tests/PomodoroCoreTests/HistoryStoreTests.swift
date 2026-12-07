import Foundation
import Testing
@testable import PomodoroCore

@Suite struct HistoryStoreTests {
    @Test func fileRoundTripCreatesDirectory() {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("nested/deeper/history.json")
        let records = [focusRecord(endedAt: Date(timeIntervalSince1970: 1_800_000_123.456)), focusRecord(endedAt: Date(timeIntervalSince1970: 1_700_000_000), completed: false, elapsed: 300)]
        HistoryStore(fileURL: url).save(records)
        #expect(FileManager.default.fileExists(atPath: url.path))
        #expect(HistoryStore(fileURL: url).load() == records)
    }

    @Test func missingFileLoadsEmpty() {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        #expect(HistoryStore(fileURL: directory.appendingPathComponent("none.json")).load().isEmpty)
    }

    @Test func corruptFileLoadsEmpty() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("history.json")
        try Data("garbage".utf8).write(to: url)
        #expect(HistoryStore(fileURL: url).load().isEmpty)
    }

    @Test func saveOverwrites() {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = HistoryStore(fileURL: directory.appendingPathComponent("history.json"))
        store.save([focusRecord(endedAt: Date(timeIntervalSince1970: 1_800_000_000))])
        store.save([])
        #expect(store.load().isEmpty)
    }

    @Test func inMemoryRoundTrip() {
        let record = focusRecord(endedAt: Date(timeIntervalSince1970: 1_800_000_000))
        let store = HistoryStore.inMemory([record])
        #expect(store.load() == [record])
        store.save([])
        #expect(store.load().isEmpty)
    }

    @Test func corruptFileIsMovedAsideAndNotOverwritten() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("history.json")
        let aside = directory.appendingPathComponent("history.corrupt.json")
        try Data("garbage".utf8).write(to: url)
        let store = HistoryStore(fileURL: url)
        #expect(store.load().isEmpty)
        #expect(!FileManager.default.fileExists(atPath: url.path))
        #expect(try Data(contentsOf: aside) == Data("garbage".utf8))
        store.save([focusRecord(endedAt: Date(timeIntervalSince1970: 1_800_000_000))])
        #expect(try Data(contentsOf: aside) == Data("garbage".utf8))
    }

    @Test func newerCorruptFileReplacesOlderAside() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("history.json")
        let aside = directory.appendingPathComponent("history.corrupt.json")
        try Data("first".utf8).write(to: url)
        _ = HistoryStore(fileURL: url).load()
        try Data("second".utf8).write(to: url)
        _ = HistoryStore(fileURL: url).load()
        #expect(try Data(contentsOf: aside) == Data("second".utf8))
    }

    @Test func missingFileLeavesNoAside() {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        _ = HistoryStore(fileURL: directory.appendingPathComponent("history.json")).load()
        #expect(!FileManager.default.fileExists(atPath: directory.appendingPathComponent("history.corrupt.json").path))
    }
}
