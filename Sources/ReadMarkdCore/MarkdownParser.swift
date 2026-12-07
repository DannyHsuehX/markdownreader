import Foundation

/// Parses Markdown into the block model the reader renders.
///
/// The parser covers the subset that matters for reading READMEs and notes:
/// ATX and Setext headings, paragraphs, fenced code, block quotes, ordered and
/// unordered lists (including task items), thematic breaks, and pipe tables.
/// It deliberately does not build a full CommonMark tree.
public struct MarkdownParser {
    public init() {}

    /// Parses `source` into blocks plus outline headings.
    public func parse(_ source: String) -> ParsedDocument {
        DocumentBuilder().parse(source)
    }
}

private final class DocumentBuilder {
    private var nextID = 0
    private var headings: [Heading] = []

    func parse(_ source: String) -> ParsedDocument {
        var normalized = source
        if normalized.hasPrefix("\u{FEFF}") {
            normalized.removeFirst()
        }
        normalized = normalized
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let blocks = parseBlocks(normalized.components(separatedBy: "\n"))
        return ParsedDocument(blocks: blocks, headings: headings)
    }

    private func parseBlocks(_ lines: [String]) -> [MarkdownBlock] {
        var blocks: [MarkdownBlock] = []
        var paragraph: [String] = []
        var index = 0

        func flushParagraph() {
            guard !paragraph.isEmpty else { return }
            let text = paragraph.joined(separator: " ")
            paragraph.removeAll()
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            blocks.append(makeBlock(.paragraph(inline(text))))
        }

        while index < lines.count {
            let line = lines[index]
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.isEmpty {
                flushParagraph()
                index += 1
                continue
            }

            if let fence = fenceStart(trimmed) {
                flushParagraph()
                index += 1
                var code: [String] = []
                while index < lines.count, !isFenceEnd(lines[index], fence: fence) {
                    code.append(lines[index])
                    index += 1
                }
                if index < lines.count {
                    index += 1
                }
                let language = fence.info.isEmpty ? nil : fence.info
                blocks.append(makeBlock(.code(language: language, text: code.joined(separator: "\n"))))
                continue
            }

            if paragraph.count == 1, let level = setextLevel(trimmed) {
                let text = inline(paragraph[0])
                paragraph.removeAll()
                let block = makeBlock(.heading(level: level, text: text))
                blocks.append(block)
                headings.append(Heading(id: block.id, level: level, title: String(text.characters)))
                index += 1
                continue
            }

            if let (level, text) = headingLine(trimmed) {
                flushParagraph()
                let parsed = inline(text)
                let block = makeBlock(.heading(level: level, text: parsed))
                blocks.append(block)
                headings.append(Heading(id: block.id, level: level, title: String(parsed.characters)))
                index += 1
                continue
            }

            if isThematicBreak(trimmed) {
                flushParagraph()
                blocks.append(makeBlock(.rule))
                index += 1
                continue
            }

            if trimmed.hasPrefix(">") {
                flushParagraph()
                var quoted: [String] = []
                while index < lines.count {
                    let candidate = lines[index].trimmingCharacters(in: .whitespaces)
                    guard candidate.hasPrefix(">") else { break }
                    quoted.append(stripQuoteMarker(candidate))
                    index += 1
                }
                blocks.append(makeBlock(.quote(parseBlocks(quoted))))
                continue
            }

            if let item = listItem(in: line) {
                flushParagraph()
                index += 1
                var itemText = item.text
                while index < lines.count {
                    let next = lines[index]
                    let nextTrimmed = next.trimmingCharacters(in: .whitespaces)
                    if nextTrimmed.isEmpty { break }
                    if listItem(in: next) != nil { break }
                    if leadingIndent(next) < item.indent + 2 { break }
                    itemText += " " + nextTrimmed
                    index += 1
                }
                blocks.append(makeBlock(.listItem(
                    depth: item.depth,
                    ordered: item.ordered,
                    ordinal: item.ordinal,
                    checked: item.checked,
                    text: inline(itemText)
                )))
                continue
            }

            if trimmed.contains("|"),
               index + 1 < lines.count,
               isTableSeparator(lines[index + 1]) {
                flushParagraph()
                let headers = tableCells(line).map { inline($0) }
                index += 2
                var rows: [[AttributedString]] = []
                while index < lines.count {
                    let candidate = lines[index].trimmingCharacters(in: .whitespaces)
                    guard candidate.contains("|"), !isTableSeparator(lines[index]) else { break }
                    var cells = tableCells(lines[index])
                    if cells.count < headers.count {
                        cells.append(contentsOf: Array(repeating: "", count: headers.count - cells.count))
                    }
                    rows.append(Array(cells.prefix(headers.count)).map { inline($0) })
                    index += 1
                }
                blocks.append(makeBlock(.table(headers: headers, rows: rows)))
                continue
            }

            paragraph.append(trimmed)
            index += 1
        }

        flushParagraph()
        return blocks
    }

    private func makeBlock(_ content: MarkdownBlock.Content) -> MarkdownBlock {
        defer { nextID += 1 }
        return MarkdownBlock(id: nextID, content: content)
    }

    private func inline(_ string: String) -> AttributedString {
        var options = AttributedString.MarkdownParsingOptions()
        options.interpretedSyntax = .inlineOnlyPreservingWhitespace
        if let attributed = try? AttributedString(markdown: string, options: options) {
            return attributed
        }
        return AttributedString(string)
    }

    // MARK: - Fenced code

    private struct Fence {
        let character: Character
        let count: Int
        let info: String
    }

    private func fenceStart(_ trimmed: String) -> Fence? {
        guard let first = trimmed.first, first == "`" || first == "~" else { return nil }
        let marker = trimmed.prefix(while: { $0 == first })
        guard marker.count >= 3 else { return nil }
        let info = String(trimmed.dropFirst(marker.count)).trimmingCharacters(in: .whitespaces)
        if first == "`" && info.contains("`") { return nil }
        return Fence(character: first, count: marker.count, info: info)
    }

    private func isFenceEnd(_ line: String, fence: Fence) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.first == fence.character else { return false }
        let marker = trimmed.prefix(while: { $0 == fence.character })
        guard marker.count >= fence.count else { return false }
        return String(trimmed.dropFirst(marker.count)).trimmingCharacters(in: .whitespaces).isEmpty
    }

    // MARK: - Headings and rules

    private func setextLevel(_ trimmed: String) -> Int? {
        guard !trimmed.isEmpty else { return nil }
        if trimmed.allSatisfy({ $0 == "=" }) { return 1 }
        if trimmed.count >= 2, trimmed.allSatisfy({ $0 == "-" }) { return 2 }
        return nil
    }

    private func headingLine(_ trimmed: String) -> (Int, String)? {
        let hashes = trimmed.prefix(while: { $0 == "#" })
        guard (1...6).contains(hashes.count) else { return nil }
        let rest = trimmed.dropFirst(hashes.count)
        guard rest.isEmpty || rest.first == " " || rest.first == "\t" else { return nil }
        var text = String(rest).trimmingCharacters(in: .whitespaces)
        if let range = text.range(of: #"\s+#+\s*$"#, options: .regularExpression) {
            text.removeSubrange(range)
        }
        return (hashes.count, text)
    }

    private func isThematicBreak(_ trimmed: String) -> Bool {
        let compact = trimmed.filter { $0 != " " && $0 != "\t" }
        guard compact.count >= 3, let first = compact.first, first == "-" || first == "*" || first == "_" else {
            return false
        }
        return compact.allSatisfy { $0 == first }
    }

    // MARK: - Quotes

    private func stripQuoteMarker(_ trimmed: String) -> String {
        var content = trimmed.dropFirst()
        if content.first == " " {
            content = content.dropFirst()
        }
        return String(content)
    }

    // MARK: - Lists

    private struct ListItemInfo {
        let indent: Int
        let depth: Int
        let ordered: Bool
        let ordinal: Int
        let checked: Bool?
        let text: String
    }

    private func leadingIndent(_ line: String) -> Int {
        var width = 0
        for character in line {
            if character == " " {
                width += 1
            } else if character == "\t" {
                width += 4
            } else {
                break
            }
        }
        return width
    }

    private func listItem(in line: String) -> ListItemInfo? {
        let indent = leadingIndent(line)
        let content = line.drop(while: { $0 == " " || $0 == "\t" })
        guard let first = content.first else { return nil }
        let depth = min(indent / 2, 8)

        if first == "-" || first == "*" || first == "+" {
            let after = content.dropFirst()
            guard after.first == " " || after.first == "\t" else { return nil }
            var text = String(after).trimmingCharacters(in: .whitespaces)
            var checked: Bool?
            if text.hasPrefix("[ ] ") || text == "[ ]" {
                checked = false
                text = String(text.dropFirst(3)).trimmingCharacters(in: .whitespaces)
            } else if text.hasPrefix("[x] ") || text.hasPrefix("[X] ") || text == "[x]" || text == "[X]" {
                checked = true
                text = String(text.dropFirst(3)).trimmingCharacters(in: .whitespaces)
            }
            return ListItemInfo(
                indent: indent,
                depth: depth,
                ordered: false,
                ordinal: 0,
                checked: checked,
                text: text
            )
        }

        let digits = content.prefix(while: { $0.isNumber })
        guard !digits.isEmpty, let ordinal = Int(digits) else { return nil }
        let afterDigits = content.dropFirst(digits.count)
        guard let delimiter = afterDigits.first, delimiter == "." || delimiter == ")" else { return nil }
        let afterDelimiter = afterDigits.dropFirst()
        guard afterDelimiter.first == " " || afterDelimiter.first == "\t" else { return nil }
        return ListItemInfo(
            indent: indent,
            depth: depth,
            ordered: true,
            ordinal: ordinal,
            checked: nil,
            text: String(afterDelimiter).trimmingCharacters(in: .whitespaces)
        )
    }

    // MARK: - Tables

    private func isTableSeparator(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.contains("|"), trimmed.contains("-") else { return false }
        return trimmed.allSatisfy { $0 == "|" || $0 == "-" || $0 == ":" || $0 == " " || $0 == "\t" }
    }

    private func tableCells(_ line: String) -> [String] {
        var trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("|") { trimmed.removeFirst() }
        if trimmed.hasSuffix("|") { trimmed.removeLast() }

        var cells: [String] = []
        var current = ""
        var escaped = false
        for character in trimmed {
            if escaped {
                current.append(character)
                escaped = false
            } else if character == "\\" {
                escaped = true
            } else if character == "|" {
                cells.append(current.trimmingCharacters(in: .whitespaces))
                current = ""
            } else {
                current.append(character)
            }
        }
        cells.append(current.trimmingCharacters(in: .whitespaces))
        return cells
    }
}
