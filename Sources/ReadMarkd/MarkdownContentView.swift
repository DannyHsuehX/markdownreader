import ReadMarkdCore
import SwiftUI

/// The reading column. Blocks are laid out lazily so long documents stay cheap.
struct MarkdownContentView: View {
    let blocks: [MarkdownBlock]
    let baseSize: CGFloat

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            if blocks.isEmpty {
                Text("Nothing to read")
                    .font(.system(size: baseSize))
                    .foregroundStyle(.secondary)
            } else {
                ForEach(blocks) { block in
                    BlockView(block: block, baseSize: baseSize)
                }
            }
        }
    }
}

/// Renders one block and tags it with an anchor for outline navigation.
struct BlockView: View {
    let block: MarkdownBlock
    let baseSize: CGFloat

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .id(block.id)
    }

    @ViewBuilder
    private var content: some View {
        switch block.content {
        case .heading(let level, let text):
            InlineText(attributed: text, size: headingSize(level), weight: .bold)
                .padding(.top, baseSize * (level <= 2 ? 1.1 : 0.8))
                .padding(.bottom, baseSize * 0.35)

        case .paragraph(let text):
            InlineText(attributed: text, size: baseSize)
                .padding(.bottom, baseSize * 0.85)

        case .code(let language, let text):
            CodeBlockView(language: language, code: text, baseSize: baseSize)
                .padding(.bottom, baseSize * 0.9)

        case .quote(let blocks):
            QuoteView(blocks: blocks, baseSize: baseSize)
                .padding(.bottom, baseSize * 0.85)

        case .listItem(let depth, let ordered, let ordinal, let checked, let text):
            ListItemView(
                depth: depth,
                ordered: ordered,
                ordinal: ordinal,
                checked: checked,
                text: text,
                baseSize: baseSize
            )
            .padding(.bottom, baseSize * 0.3)

        case .rule:
            Rectangle()
                .fill(Color.secondary.opacity(0.25))
                .frame(height: 1)
                .padding(.vertical, baseSize * 0.75)

        case .table(let headers, let rows):
            TableBlockView(headers: headers, rows: rows, baseSize: baseSize)
                .padding(.bottom, baseSize * 0.95)
        }
    }

    private func headingSize(_ level: Int) -> CGFloat {
        switch level {
        case 1: return baseSize * 1.85
        case 2: return baseSize * 1.5
        case 3: return baseSize * 1.28
        case 4: return baseSize * 1.14
        case 5: return baseSize * 1.04
        default: return baseSize
        }
    }
}

/// A paragraph-like run of inline Markdown.
///
/// Code spans get a monospaced font and a subtle background, sized relative to
/// the reader's current text size.
struct InlineText: View {
    let attributed: AttributedString
    let size: CGFloat
    let weight: Font.Weight

    init(attributed: AttributedString, size: CGFloat, weight: Font.Weight = .regular) {
        self.attributed = attributed
        self.size = size
        self.weight = weight
    }

    var body: some View {
        Text(styled)
            .font(.system(size: size, weight: weight))
            .lineSpacing(size * 0.32)
    }

    private var styled: AttributedString {
        var result = attributed
        let codeRanges = result.runs.compactMap { run in
            run.inlinePresentationIntent?.contains(.code) == true ? run.range : nil
        }
        for range in codeRanges {
            result[range].font = .system(size: size * 0.9, weight: .regular, design: .monospaced)
            result[range].backgroundColor = Color.secondary.opacity(0.14)
        }
        return result
    }
}

/// A fenced code block with an optional language label.
struct CodeBlockView: View {
    let language: String?
    let code: String
    let baseSize: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let language, !language.isEmpty {
                Text(language.uppercased())
                    .font(.system(size: max(9, baseSize * 0.62), weight: .semibold, design: .monospaced))
                    .foregroundStyle(.tertiary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                Text(code)
                    .font(.system(size: baseSize * 0.9, design: .monospaced))
                    .lineSpacing(baseSize * 0.22)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

/// A block quote; nested quotes recurse through `AnyView` to keep the type finite.
struct QuoteView: View {
    let blocks: [MarkdownBlock]
    let baseSize: CGFloat

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                .fill(Color.secondary.opacity(0.35))
                .frame(width: 3)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(blocks) { block in
                    AnyView(BlockView(block: block, baseSize: baseSize))
                }
            }
            .foregroundStyle(.secondary)
        }
        .padding(.leading, 2)
    }
}

/// One list item, including task list checkboxes.
struct ListItemView: View {
    let depth: Int
    let ordered: Bool
    let ordinal: Int
    let checked: Bool?
    let text: AttributedString
    let baseSize: CGFloat

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            marker
                .font(.system(size: baseSize, weight: .regular, design: ordered ? .monospaced : .default))
                .frame(width: markerWidth, alignment: .trailing)
            InlineText(attributed: text, size: baseSize)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, CGFloat(min(depth, 8)) * 18)
    }

    @ViewBuilder
    private var marker: some View {
        if let checked {
            Image(systemName: checked ? "checkmark.square.fill" : "square")
                .font(.system(size: baseSize * 0.9))
                .foregroundStyle(checked ? Color.accentColor : Color.secondary)
        } else if ordered {
            Text("\(ordinal).")
                .foregroundStyle(.secondary)
        } else {
            Text("•")
                .foregroundStyle(.secondary)
        }
    }

    private var markerWidth: CGFloat {
        baseSize * (ordered ? 1.7 : 0.9)
    }
}

/// A pipe table rendered with SwiftUI's native Grid.
struct TableBlockView: View {
    let headers: [AttributedString]
    let rows: [[AttributedString]]
    let baseSize: CGFloat

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 22, verticalSpacing: 9) {
            GridRow {
                ForEach(headers.indices, id: \.self) { index in
                    InlineText(attributed: headers[index], size: baseSize * 0.94, weight: .semibold)
                }
            }
            ForEach(rows.indices, id: \.self) { rowIndex in
                GridRow {
                    ForEach(rows[rowIndex].indices, id: \.self) { cellIndex in
                        InlineText(attributed: rows[rowIndex][cellIndex], size: baseSize * 0.94)
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.12), lineWidth: 1)
        )
    }
}
