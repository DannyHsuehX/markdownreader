import XCTest
@testable import ReadMarkdCore

final class MarkdownFileLoaderTests: XCTestCase {
    private var directoryURL: URL!

    override func setUpWithError() throws {
        try super.setUpWithError()
        directoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("MarkdownFileLoaderTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directoryURL)
        directoryURL = nil
        try super.tearDownWithError()
    }

    private func makeFile(named name: String, data: Data) throws -> URL {
        let url = directoryURL.appendingPathComponent(name)
        try data.write(to: url)
        return url
    }

    func testLoadsUtf8Markdown() throws {
        let url = try makeFile(named: "note.md", data: Data("# Title\n\nHello **world**.".utf8))

        let parsed = try MarkdownFileLoader().load(url: url)

        XCTAssertEqual(parsed.headings.map(\.title), ["Title"])
        XCTAssertEqual(parsed.blocks.count, 2)
    }

    func testFallsBackToIsoLatin1() throws {
        // "caf\xE9" is invalid utf8 but decodes as "café" in isoLatin1.
        let url = try makeFile(named: "latin.md", data: Data([0x63, 0x61, 0x66, 0xE9]))

        let parsed = try MarkdownFileLoader().load(url: url)

        XCTAssertEqual(parsed.blocks.first?.plainText, "café")
    }

    func testMissingFileThrowsUnreadable() {
        let url = directoryURL.appendingPathComponent("missing.md")

        XCTAssertThrowsError(try MarkdownFileLoader().load(url: url)) { error in
            XCTAssertEqual(error as? MarkdownFileLoader.LoadError, .unreadable)
        }
    }
}
