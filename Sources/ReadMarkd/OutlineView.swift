import ReadMarkdCore
import SwiftUI

/// Sidebar table of contents. Selecting a heading scrolls the reader to it.
struct OutlineView: View {
    let headings: [Heading]
    @Binding var selection: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("OUTLINE")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 6)

            if headings.isEmpty {
                emptyState
            } else {
                List(selection: $selection) {
                    ForEach(headings) { heading in
                        Text(heading.title.isEmpty ? "Untitled" : heading.title)
                            .font(.system(size: 12.5, weight: heading.level <= 2 ? .semibold : .regular))
                            .foregroundStyle(heading.level <= 2 ? .primary : .secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .padding(.leading, CGFloat(max(0, heading.level - 1)) * 11)
                            .padding(.vertical, 2)
                            .tag(heading.id)
                    }
                }
                .listStyle(.sidebar)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "list.bullet.indent")
                .font(.system(size: 20))
                .foregroundStyle(.tertiary)
            Text("No headings")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
