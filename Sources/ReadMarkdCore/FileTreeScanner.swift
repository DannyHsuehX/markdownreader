import Foundation

/// Scans a directory into a ``FileNode`` tree of folders and Markdown files.
///
/// Rules: dotfiles are skipped, package directories (`.app`, `.bundle`, …)
/// are treated as opaque, symlinked folders are not followed (so cycles
/// cannot form), and only Markdown file extensions are included. Folders
/// sort before files, both in localized alphabetical order.
public struct FileTreeScanner: Sendable {
    /// Extensions accepted as Markdown documents, compared lowercased.
    public static let markdownExtensions: Set<String> = ["md", "markdown", "mdown", "mkd", "mkdn"]

    /// Maximum number of directory entries visited before the scan truncates.
    private let entryBudget: Int

    public init(entryBudget: Int = 20_000) {
        self.entryBudget = entryBudget
    }

    /// Builds the file tree for `root`. Synchronous and nonisolated; call it
    /// off the main thread for large folders.
    public func scan(root: URL) throws -> FileNode {
        var remaining = entryBudget
        let (children, truncated) = scanChildren(of: root, remaining: &remaining)
        return FileNode(
            url: root,
            name: root.lastPathComponent,
            kind: .folder,
            children: children,
            isTruncated: truncated
        )
    }

    private func scanChildren(of directory: URL, remaining: inout Int) -> (nodes: [FileNode], truncated: Bool) {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.isDirectoryKey, .isPackageKey, .isSymbolicLinkKey],
            options: [.skipsHiddenFiles]
        )) ?? []

        var folders: [FileNode] = []
        var files: [FileNode] = []
        var truncated = false

        for url in urls {
            guard remaining > 0 else {
                truncated = true
                break
            }
            remaining -= 1

            let name = url.lastPathComponent
            if name.hasPrefix(".") { continue }

            let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey, .isSymbolicLinkKey])
            let isSymlink = values?.isSymbolicLink ?? false
            let isPackage = values?.isPackage ?? false
            let isDirectory = values?.isDirectory ?? false

            if isSymlink {
                // Follow the link only far enough to classify it; linked
                // folders are skipped so cycles cannot form.
                let resolved = url.resolvingSymlinksInPath()
                let resolvedIsDirectory = (try? resolved.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory ?? false
                if !resolvedIsDirectory, Self.markdownExtensions.contains(url.pathExtension.lowercased()) {
                    files.append(FileNode(url: url, name: name, kind: .markdown))
                }
                continue
            }

            if isDirectory {
                if isPackage { continue }
                let (children, childTruncated) = scanChildren(of: url, remaining: &remaining)
                truncated = truncated || childTruncated
                folders.append(FileNode(url: url, name: name, kind: .folder, children: children))
            } else if Self.markdownExtensions.contains(url.pathExtension.lowercased()) {
                files.append(FileNode(url: url, name: name, kind: .markdown))
            }
        }

        let byName: (FileNode, FileNode) -> Bool = {
            $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
        folders.sort(by: byName)
        files.sort(by: byName)
        return (folders + files, truncated)
    }
}
