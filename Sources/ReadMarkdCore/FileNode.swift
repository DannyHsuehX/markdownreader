import Foundation

/// A node in the workspace file tree: a folder or a Markdown document.
///
/// The `url` is the stable identity. Folder expansion state in the sidebar
/// survives tree refreshes because re-scans produce the same urls.
public struct FileNode: Identifiable, Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        case folder
        case markdown
    }

    /// Absolute file url of this entry.
    public let url: URL

    /// Display name, including the file extension for documents.
    public let name: String

    public let kind: Kind

    /// Child entries for folders; `nil` for documents. An empty array is a
    /// folder that contains no Markdown documents or subfolders.
    public var children: [FileNode]?

    /// Whether the scan stopped early because the entry budget was exceeded.
    public let isTruncated: Bool

    public init(
        url: URL,
        name: String,
        kind: Kind,
        children: [FileNode]? = nil,
        isTruncated: Bool = false
    ) {
        self.url = url
        self.name = name
        self.kind = kind
        self.children = children
        self.isTruncated = isTruncated
    }

    public var id: URL { url }
}

public extension FileNode {
    /// Every node in the tree, depth first, including the root.
    var flattened: [FileNode] {
        var result = [self]
        for child in children ?? [] {
            result.append(contentsOf: child.flattened)
        }
        return result
    }

    /// Whether the tree contains a node with the given url.
    func contains(url: URL) -> Bool {
        flattened.contains { $0.url == url }
    }
}
