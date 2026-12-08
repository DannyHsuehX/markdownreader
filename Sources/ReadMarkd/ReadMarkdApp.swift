import SwiftUI

@main
struct ReadMarkdApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        DocumentGroup(viewing: MarkdownDocument.self) { configuration in
            ReaderView(document: configuration.document)
        }
        .defaultSize(width: 980, height: 760)
        .windowToolbarStyle(.unified)
    }
}
