import AppKit
import SwiftUI

@main
struct ReadMarkdApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        if UserDefaults.standard.string(forKey: "AppleWindowTabbingMode") != "always" {
            UserDefaults.standard.set("always", forKey: "AppleWindowTabbingMode")
        }
        NSWindow.allowsAutomaticWindowTabbing = true
    }

    var body: some Scene {
        DocumentGroup(viewing: MarkdownDocument.self) { configuration in
            ReaderView(document: configuration.document)
        }
        .defaultSize(width: 980, height: 760)
        .windowToolbarStyle(.unified)
    }
}
