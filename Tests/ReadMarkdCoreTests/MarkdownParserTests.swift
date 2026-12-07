import XCTest
@testable import ReadMarkdCore

final class MarkdownParserTests: XCTestCase {
    private func parse(_ source: String) -> ParsedDocument {
        MarkdownParser().parse(source)
    }

    func testATXHeadingsFeedTheOutline() {
        let document = parse("""
        # Title

        Intro text.

        ## Section

        ### Detail
        """)

        XCTAssertEqual(document.headings.map(\.level), [1, 2, 3])
        XCTAssertEqual(document.headings.map(\.title), ["Title", "Section", "Detail"])
        XCTAssertEqual(document.blocks.count, 4)
        XCTAssertEqual(document.headings.first?.id, document.blocks.first?.id)
    }

    func testSetextHeadings() {
        let document = parse("Title\n=====\n\nSection\n---")

        XCTAssertEqual(document.headings.map(\.title), ["Title", "Section"])
        XCTAssertEqual(document.headings.map(\.level), [1, 2])
    }

    func testInlineMarkdownIsParsedOnce() {
        let document = parse("Hello **world** and `code` and [link](https://example.com).")

        guard case .paragraph(let text)? = document.blocks.first?.content else {
            return XCTFail("Expected a paragraph")
        }

        XCTAssertEqual(String(text.characters), "Hello world and code and link.")
        XCTAssertTrue(text.runs.contains { $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true })
        XCTAssertTrue(text.runs.contains { $0.inlinePresentationIntent?.contains(.code) == true })
        XCTAssertTrue(text.runs.contains { $0.link != nil })
    }

    func testFencedCodeBlock() {
        let document = parse("""
        ```swift
        let value = 1
        ```
        """)

        guard case .code(let language, let code)? = document.blocks.first?.content else {
            return XCTFail("Expected a code block")
        }

        XCTAssertEqual(language, "swift")
        XCTAssertEqual(code, "let value = 1")
    }

    func testUnclosedFenceReadsToEndOfFile() {
        let document = parse("```\nlet a = 1\nlet b = 2")

        guard case .code(let language, let code)? = document.blocks.first?.content else {
            return XCTFail("Expected a code block")
        }

        XCTAssertNil(language)
        XCTAssertEqual(code, "let a = 1\nlet b = 2")
    }

    func testNestedBlockQuote() {
        let document = parse("""
        > Outer
        >
        > > Inner
        """)

        guard case .quote(let outer)? = document.blocks.first?.content else {
            return XCTFail("Expected a quote")
        }

        XCTAssertEqual(outer.count, 2)
        XCTAssertEqual(outer[0].plainText, "Outer")

        guard case .quote(let inner) = outer[1].content else {
            return XCTFail("Expected a nested quote")
        }

        XCTAssertEqual(inner.first?.plainText, "Inner")
    }

    func testListsAndDepth() {
        let document = parse("""
        - one
        - two
          - nested
        1. first
        2. second
        """)

        XCTAssertEqual(document.blocks.count, 5)

        guard case .listItem(let depth, let ordered, _, _, let text) = document.blocks[2].content else {
            return XCTFail("Expected a nested list item")
        }
        XCTAssertEqual(depth, 1)
        XCTAssertFalse(ordered)
        XCTAssertEqual(String(text.characters), "nested")

        guard case .listItem(_, let isOrdered, let ordinal, _, _) = document.blocks[4].content else {
            return XCTFail("Expected an ordered list item")
        }
        XCTAssertTrue(isOrdered)
        XCTAssertEqual(ordinal, 2)
    }

    func testListContinuationLine() {
        let document = parse("- first line\n  continues here")

        guard case .listItem(_, _, _, _, let text)? = document.blocks.first?.content else {
            return XCTFail("Expected a list item")
        }

        XCTAssertEqual(String(text.characters), "first line continues here")
    }

    func testTaskListItems() {
        let document = parse("- [x] done\n- [ ] todo")

        guard case .listItem(_, _, _, let checked, _) = document.blocks[0].content else {
            return XCTFail("Expected a task item")
        }
        XCTAssertEqual(checked, true)

        guard case .listItem(_, _, _, let unchecked, _) = document.blocks[1].content else {
            return XCTFail("Expected a task item")
        }
        XCTAssertEqual(unchecked, false)
    }

    func testPipeTable() {
        let document = parse("""
        | Name | Value |
        | --- | ---: |
        | a | 1 |
        | b \\| c | 2 |
        """)

        guard case .table(let headers, let rows)? = document.blocks.first?.content else {
            return XCTFail("Expected a table")
        }

        XCTAssertEqual(headers.map { String($0.characters) }, ["Name", "Value"])
        XCTAssertEqual(rows.count, 2)
        XCTAssertEqual(rows[1].map { String($0.characters) }, ["b | c", "2"])
    }

    func testThematicBreakBetweenParagraphs() {
        let document = parse("before\n\n---\n\nafter")

        XCTAssertEqual(document.blocks.count, 3)
        if case .rule = document.blocks[1].content {
        } else {
            XCTFail("Expected a thematic break")
        }
    }

    func testCRLFNormalization() {
        let document = parse("# Title\r\n\r\nBody")

        XCTAssertEqual(document.headings.first?.title, "Title")
        XCTAssertEqual(document.blocks.count, 2)
    }

    func testUTF8ByteOrderMarkIsIgnored() {
        let document = parse("\u{FEFF}# Title\n\nBody")

        XCTAssertEqual(document.headings.first?.title, "Title")
    }

    func testEmptySource() {
        let document = parse("")

        XCTAssertTrue(document.blocks.isEmpty)
        XCTAssertTrue(document.headings.isEmpty)
    }

    func testHeadingTrailingHashesAreRemoved() {
        let document = parse("## Title ##")

        XCTAssertEqual(document.headings.first?.title, "Title")
    }
}
