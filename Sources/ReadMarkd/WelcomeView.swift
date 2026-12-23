import SwiftUI

/// Shown when no folder or file is open yet.
struct WelcomeView: View {
    let openFile: () -> Void
    let openFolder: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 44))
                .foregroundStyle(.tertiary)
            Text("Open a folder or a Markdown file to start reading.")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Button("Open File…", action: openFile)
                Button("Open Folder…", action: openFolder)
                    .buttonStyle(.borderedProminent)
            }
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
