import XCTest
@testable import ReadMarkdCore

final class FileSystemWatcherTests: XCTestCase {
    private var directoryURL: URL!
    private var watcher: FileSystemWatcher!

    override func setUpWithError() throws {
        try super.setUpWithError()
        directoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("FileSystemWatcherTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        watcher = FileSystemWatcher()
    }

    override func tearDownWithError() throws {
        watcher.removeAll()
        watcher = nil
        try? FileManager.default.removeItem(at: directoryURL)
        directoryURL = nil
        try super.tearDownWithError()
    }

    func testDirectoryWatchFiresWhenAFileIsAdded() throws {
        let added = expectation(description: "directory change observed")
        watcher.watchDirectory(at: directoryURL) { _ in added.fulfill() }

        try Data("# New".utf8).write(to: directoryURL.appendingPathComponent("new.md"))

        waitForExpectations(timeout: 5)
    }

    func testFileWatchReportsModification() throws {
        let fileURL = directoryURL.appendingPathComponent("note.md")
        try Data("# One".utf8).write(to: fileURL)

        let modified = expectation(description: "file modification observed")
        watcher.watchFile(at: fileURL) { event in
            if event == .modified { modified.fulfill() }
        }

        try Data("# One\n\nMore.".utf8).write(to: fileURL)

        waitForExpectations(timeout: 5)
    }

    func testFileWatchReportsRenameOrDelete() throws {
        let fileURL = directoryURL.appendingPathComponent("note.md")
        try Data("# One".utf8).write(to: fileURL)

        let moved = expectation(description: "file rename observed")
        watcher.watchFile(at: fileURL) { event in
            if event == .movedOrDeleted { moved.fulfill() }
        }

        try FileManager.default.moveItem(
            at: fileURL,
            to: directoryURL.appendingPathComponent("renamed.md")
        )

        waitForExpectations(timeout: 5)
    }
}
