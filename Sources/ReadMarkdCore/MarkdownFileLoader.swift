import Foundation

/// Reads a Markdown file and parses it, tolerating utf8 and isoLatin1
/// encodings (same fallback the document-based reader used).
public struct MarkdownFileLoader: Sendable {
    public enum LoadError: Error, Equatable {
        /// The file could not be read at all (missing, permissions, …).
        case unreadable
        /// The bytes could not be decoded as text.
        case undecodable
    }

    public init() {}

    /// Synchronous and nonisolated; call it off the main thread for large
    /// documents.
    public func load(url: URL) throws -> ParsedDocument {
        guard let data = try? Data(contentsOf: url) else {
            throw LoadError.unreadable
        }
        guard let text = String(data: data, encoding: .utf8)
            ?? String(data: data, encoding: .isoLatin1) else {
            throw LoadError.undecodable
        }
        return MarkdownParser().parse(text)
    }
}
