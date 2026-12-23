import SwiftUI

/// Menu commands shared by the workspace window.
struct AppCommands: Commands {
    let store: WorkspaceStore

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Open File…") {
                store.requestOpenFile()
            }
            .keyboardShortcut("o")

            Button("Open Folder…") {
                store.requestOpenFolder()
            }
            .keyboardShortcut("o", modifiers: [.command, .shift])
        }

        CommandGroup(after: .sidebar) {
            Button("Refresh Tree") {
                store.refreshTree()
            }
            .keyboardShortcut("r")

            OutlineToggle()
        }
    }
}

/// Menu toggle bound to the same app storage the window's inspector uses.
private struct OutlineToggle: View {
    @AppStorage("readerShowsOutline") private var showsOutline = false

    var body: some View {
        Toggle("Outline", isOn: $showsOutline)
            .keyboardShortcut("0", modifiers: [.command, .option])
    }
}
