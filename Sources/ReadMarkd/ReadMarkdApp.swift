import AppKit
import SwiftUI

@main
struct ReadMarkdApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var workspace = WorkspaceStore()

    init() {
        if UserDefaults.standard.string(forKey: "AppleWindowTabbingMode") != "always" {
            UserDefaults.standard.set("always", forKey: "AppleWindowTabbingMode")
        }
        NSWindow.allowsAutomaticWindowTabbing = true
    }

    var body: some Scene {
        WindowGroup {
            WorkspaceView()
                .environmentObject(workspace)
                .onOpenURL { url in
                    workspace.open(url: url)
                }
        }
        .commands {
            AppCommands(store: workspace)
        }
        .defaultSize(width: 1080, height: 760)
        .windowToolbarStyle(.unified)
    }
}
