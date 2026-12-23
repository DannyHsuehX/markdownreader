import XCTest
@testable import ReadMarkdCore

final class FileTreeScannerTests: XCTestCase {
    private var rootURL: URL!

    override func setUpWithError() throws {
        try super.setUpWithError()
        rootURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("FileTreeScannerTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: rootURL, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: rootURL)
        rootURL = nil
        try super.tearDownWithError()
    }

    private func makeFile(_ relativePath: String, contents: String = "# Note") throws {
        let url = rootURL.appendingPathComponent(relativePath)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try contents.write(to: url, atomically: true, encoding: .utf8)
    }

    private func makeDirectory(_ relativePath: String) throws {
        try FileManager.default.createDirectory(
            at: rootURL.appendingPathComponent(relativePath),
            withIntermediateDirectories: true
        )
    }

    private func scan(budget: Int = 20_000) throws -> FileNode {
        try FileTreeScanner(entryBudget: budget).scan(root: rootURL)
    }

    func testFoldersSortBeforeFilesAlphabetically() throws {
        try makeFile("zebra.md")
        try makeFile("Alpha.md")
        try makeFile("b-folder/note.md")
        try makeFile("a-folder/x.md")

        let tree = try scan()

        XCTAssertEqual(
            tree.children?.map(\.name),
            ["a-folder", "b-folder", "Alpha.md", "zebra.md"]
        )
    }

    func testOnlyMarkdownExtensionsAreIncludedCaseInsensitively() throws {
        try makeFile("keep.md")
        try makeFile("keep.markdown")
        try makeFile("keep.mdown")
        try makeFile("keep.mkd")
        try makeFile("keep.mkdn")
        try makeFile("UPPER.MD")
        try makeFile("readme.txt")
        try makeFile("notes")

        let tree = try scan()

        XCTAssertEqual(
            Set(tree.children?.map(\.name) ?? []),
            ["keep.md", "keep.markdown", "keep.mdown", "keep.mkd", "keep.mkdn", "UPPER.MD"]
        )
    }

    func testDotfilesAndHiddenDirectoriesAreSkipped() throws {
        try makeFile("visible.md")
        try makeFile(".hidden.md")
        try makeFile(".hidden-dir/y.md")

        let tree = try scan()

        XCTAssertEqual(tree.children?.map(\.name), ["visible.md"])
        XCTAssertEqual(tree.flattened.count, 2)
    }

    func testPackageDirectoriesAreSkipped() throws {
        try makeFile("Fake.app/Contents/inner.md")
        try makeFile("visible.md")

        let tree = try scan()

        XCTAssertEqual(tree.children?.map(\.name), ["visible.md"])
    }

    func testEmptyFolderIsKeptWithEmptyChildren() throws {
        try makeDirectory("empty-folder")

        let tree = try scan()

        XCTAssertEqual(tree.children?.count, 1)
        let folder = try XCTUnwrap(tree.children?.first)
        XCTAssertEqual(folder.kind, .folder)
        XCTAssertEqual(folder.children, [])
    }

    func testSymlinkedDirectoriesAreNotFollowedButSymlinkedFilesAreShown() throws {
        try makeFile("real/note.md")
        try FileManager.default.createSymbolicLink(
            at: rootURL.appendingPathComponent("linked-folder"),
            withDestinationURL: rootURL.appendingPathComponent("real")
        )
        try FileManager.default.createSymbolicLink(
            at: rootURL.appendingPathComponent("linked.md"),
            withDestinationURL: rootURL.appendingPathComponent("real/note.md")
        )

        let tree = try scan()

        let names = tree.flattened.map(\.name)
        XCTAssertFalse(names.contains("linked-folder"))
        XCTAssertEqual(names.filter { $0 == "note.md" }.count, 1)
        XCTAssertTrue(names.contains("linked.md"))
    }

    func testEntryBudgetTruncatesTheScan() throws {
        for index in 0..<5 {
            try makeFile("file\(index).md")
        }

        let tree = try scan(budget: 2)

        XCTAssertTrue(tree.isTruncated)
    }

    func testUnreadableDirectoryKeepsFolderNodeWithNoChildren() throws {
        try makeFile("sealed/inner.md")
        let sealedURL = rootURL.appendingPathComponent("sealed")
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: sealedURL.path)
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: sealedURL.path)
        }

        let tree = try scan()

        let folder = try XCTUnwrap(tree.children?.first { $0.name == "sealed" })
        XCTAssertEqual(folder.kind, .folder)
        XCTAssertEqual(folder.children, [])
    }
}
