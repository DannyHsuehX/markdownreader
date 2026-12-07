import ReadMarkdCore
import SwiftUI

/// The document window: outline sidebar, reading column, and text size controls.
struct ReaderView: View {
    @ObservedObject var document: MarkdownDocument
    @AppStorage("readerFontSize") private var fontSize: Double = 16
    @State private var selectedHeading: Int?
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    private var parsed: ParsedDocument { document.parsed }
    private var textSize: CGFloat { CGFloat(fontSize) }

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            OutlineView(headings: parsed.headings, selection: $selectedHeading)
                .navigationSplitViewColumnWidth(min: 180, ideal: 230, max: 320)
        } detail: {
            readingPane
        }
        .frame(minWidth: 560, minHeight: 420)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button(action: decreaseTextSize) {
                    Image(systemName: "textformat.size.smaller")
                }
                .help("Decrease Text Size")
                .accessibilityLabel("Decrease Text Size")
                .keyboardShortcut("-", modifiers: .command)

                Button(action: increaseTextSize) {
                    Image(systemName: "textformat.size.larger")
                }
                .help("Increase Text Size")
                .accessibilityLabel("Increase Text Size")
                .keyboardShortcut("=", modifiers: .command)
            }
        }
        .onAppear {
            if parsed.headings.isEmpty {
                columnVisibility = .detailOnly
            }
        }
    }

    private var readingPane: some View {
        ScrollViewReader { proxy in
            ScrollView {
                MarkdownContentView(blocks: parsed.blocks, baseSize: textSize)
                    .frame(maxWidth: 760, alignment: .leading)
                    .padding(.horizontal, 44)
                    .padding(.vertical, 36)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .textSelection(.enabled)
            .onChange(of: selectedHeading) { _, headingID in
                guard let headingID else { return }
                withAnimation(.easeInOut(duration: 0.2)) {
                    proxy.scrollTo(headingID, anchor: .top)
                }
            }
        }
    }

    private func increaseTextSize() {
        fontSize = min(30, fontSize + 1)
    }

    private func decreaseTextSize() {
        fontSize = max(12, fontSize - 1)
    }
}
