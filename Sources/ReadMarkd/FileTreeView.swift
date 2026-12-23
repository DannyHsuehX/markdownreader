import ReadMarkdCore
import SwiftUI

/// Sidebar file tree. Folders collapse and expand; selecting a Markdown
/// file opens it in the reading pane.
struct FileTreeView: View {
    let root: FileNode
    @Binding var selection: URL?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(root.name.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 6)

            let children = root.children ?? []
            if children.isEmpty {
                emptyState
            } else {
                List(selection: $selection) {
                    OutlineGroup(children, children: \.children) { node in
                        row(for: node)
                    }
                }
                .listStyle(.sidebar)
            }

            if root.isTruncated {
                Text("Too many files — showing the first part")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func row(for node: FileNode) -> some View {
        Label(node.name, systemImage: node.kind == .folder ? "folder" : "doc.text")
            .font(.system(size: 12.5))
            .lineLimit(1)
            .truncationMode(.middle)
            // Only documents are selectable; folders just expand.
            .tag(node.kind == .markdown ? node.url : nil)
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "doc.text")
                .font(.system(size: 20))
                .foregroundStyle(.tertiary)
            Text("No Markdown files")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
