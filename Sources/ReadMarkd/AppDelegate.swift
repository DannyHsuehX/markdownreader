import AppKit

/// Enables native macOS window tabs for every ReadMarkd document window.
///
/// SwiftUI's `DocumentGroup` already supports tabbed document windows, but
/// AppKit only merges new document windows into tabs when the window tabbing
/// preference allows it. Setting the app-scoped preference makes opening a
/// second file create a tab instead of a separate window, regardless of the
/// system-wide "Prefer tabs when opening documents" setting.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = true
        UserDefaults.standard.set("always", forKey: "AppleWindowTabbingMode")
    }
}
