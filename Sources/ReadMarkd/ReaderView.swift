import ReadMarkdCore
import SwiftUI

/// The reading pane: scrollable rendered Markdown with text size controls.
struct ReaderView: View {
    let url: URL
    let parsed: ParsedDocument
    @Binding var selectedHeading: Int?
    @AppStorage("readerFontSize") private var fontSize: Double = 16

    private var textSize: CGFloat { CGFloat(fontSize) }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                MarkdownContentView(blocks: parsed.blocks, baseSize: textSize)
                    .frame(maxWidth: 760, alignment: .leading)
                    .padding(.horizontal, 44)
                    .padding(.vertical, 36)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .textSelection(.enabled)
            // Switching files starts the new document at the top.
            .id(url)
            .onChange(of: selectedHeading) { _, headingID in
                guard let headingID else { return }
                withAnimation(.easeInOut(duration: 0.2)) {
                    proxy.scrollTo(headingID, anchor: .top)
                }
            }
        }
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
    }

    private func increaseTextSize() {
        fontSize = min(30, fontSize + 1)
    }

    private func decreaseTextSize() {
        fontSize = max(12, fontSize - 1)
    }
}
