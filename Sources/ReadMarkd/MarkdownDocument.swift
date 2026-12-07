import Combine
import ReadMarkdCore
import Foundation
import SwiftUI
import UniformTypeIdentifiers

private extension UTType {
    /// `UTType.markdown` does not exist before macOS 27; import the conventional
    /// Markdown UTI explicitly so the app also works on macOS 14 and 15.
    static let markdownDocument = UTType(importedAs: "net.daringfireball.markdown")
}

/// The read-only document model used by `DocumentGroup`.
///
/// The file is decoded and parsed once when it is opened. The parsed model is
/// stored so SwiftUI body updates (font size changes, window resizing) never
/// touch the original Markdown again.
final class MarkdownDocument: ReferenceFileDocument {
    typealias Snapshot = String

    static var readableContentTypes: [UTType] { [.markdownDocument, .plainText] }
    static var writableContentTypes: [UTType] { [.markdownDocument, .plainText] }

    @Published private(set) var text: String

    /// Blocks and outline headings for the current text.
    let parsed: ParsedDocument

    init(text: String = "") {
        self.text = text
        self.parsed = MarkdownParser().parse(text)
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        guard let text = String(data: data, encoding: .utf8)
            ?? String(data: data, encoding: .isoLatin1) else {
            throw CocoaError(.fileReadInapplicableStringEncoding)
        }
        self.text = text
        self.parsed = MarkdownParser().parse(text)
    }

    func snapshot(contentType: UTType) throws -> String {
        text
    }

    func fileWrapper(snapshot: String, configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(snapshot.utf8))
    }
}
