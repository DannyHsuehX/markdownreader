import Foundation

/// A block-level element produced by ``MarkdownParser``.
///
/// Inline Markdown (emphasis, code spans, links) is parsed into
/// `AttributedString` once when the document opens, so scrolling never
/// re-parses text.
public struct MarkdownBlock: Identifiable, Sendable {
    /// Stable identity shared with the outline for scroll-to-heading.
    public let id: Int

    /// The rendered element.
    public let content: Content

    public init(id: Int, content: Content) {
        self.id = id
        self.content = content
    }

    /// The block kinds the reader can render.
    public enum Content: Sendable {
        case heading(level: Int, text: AttributedString)
        case paragraph(AttributedString)
        case code(language: String?, text: String)
        case quote([MarkdownBlock])
        case listItem(depth: Int, ordered: Bool, ordinal: Int, checked: Bool?, text: AttributedString)
        case rule
        case table(headers: [AttributedString], rows: [[AttributedString]])
    }
}

public extension MarkdownBlock {
    /// Flattened text of the block, used for tests and outline fallbacks.
    var plainText: String {
        switch content {
        case .heading(_, let text), .paragraph(let text):
            return String(text.characters)
        case .code(_, let text):
            return text
        case .quote(let blocks):
            return blocks.map(\.plainText).joined(separator: "\n")
        case .listItem(_, _, _, _, let text):
            return String(text.characters)
        case .rule:
            return ""
        case .table(let headers, let rows):
            let headerText = headers.map { String($0.characters) }
            let rowText = rows.flatMap { $0.map { String($0.characters) } }
            return (headerText + rowText).joined(separator: " ")
        }
    }
}

/// One heading entry in the outline sidebar.
public struct Heading: Identifiable, Hashable, Sendable {
    /// Matches the `id` of the heading block so the reader can scroll to it.
    public let id: Int

    /// Markdown heading level, 1 through 6.
    public let level: Int

    /// Heading text without inline Markdown syntax.
    public let title: String

    public init(id: Int, level: Int, title: String) {
        self.id = id
        self.level = level
        self.title = title
    }
}

/// The result of parsing one Markdown source.
public struct ParsedDocument: Sendable {
    public let blocks: [MarkdownBlock]
    public let headings: [Heading]

    public init(blocks: [MarkdownBlock], headings: [Heading]) {
        self.blocks = blocks
        self.headings = headings
    }
}
