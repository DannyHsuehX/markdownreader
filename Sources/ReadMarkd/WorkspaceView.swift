import AppKit
import ReadMarkdCore
import SwiftUI
import UniformTypeIdentifiers

private extension UTType {
    /// `UTType.markdown` does not exist before macOS 27; import the
    /// conventional Markdown UTI explicitly so the app also works on
    /// macOS 14 and 15.
    static let markdownDocument = UTType(importedAs: "net.daringfireball.markdown")
}

/// The workspace window: file tree sidebar, reading pane, and an outline
/// inspector for the current document.
struct WorkspaceView: View {
    @EnvironmentObject private var workspace: WorkspaceStore
    @AppStorage("readerShowsOutline") private var showsOutline = false
    @State private var selectedHeading: Int?

    var body: some View {
        content
            .fileImporter(
                isPresented: panelPresented(.file),
                allowedContentTypes: [.markdownDocument, .plainText]
            ) { result in
                if case .success(let url) = result {
                    workspace.open(url: url)
                }
            }
            .fileImporter(
                isPresented: panelPresented(.folder),
                allowedContentTypes: [.folder]
            ) { result in
                if case .success(let url) = result {
                    workspace.open(url: url)
                }
            }
            .task {
                workspace.restoreLastWorkspace()
            }
    }

    @ViewBuilder
    private var content: some View {
        if workspace.content == .empty {
            WelcomeView(
                openFile: workspace.requestOpenFile,
                openFolder: workspace.requestOpenFolder
            )
        } else {
            NavigationSplitView {
                sidebar
                    .navigationSplitViewColumnWidth(min: 180, ideal: 230, max: 340)
            } detail: {
                detail
            }
            .inspector(isPresented: $showsOutline) {
                OutlineView(
                    headings: workspace.documentState.parsed?.headings ?? [],
                    selection: $selectedHeading
                )
                .inspectorColumnWidth(min: 180, ideal: 220, max: 300)
            }
            .onChange(of: workspace.selection) { _, _ in
                selectedHeading = nil
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showsOutline.toggle()
                    } label: {
                        Image(systemName: "sidebar.right")
                    }
                    .help("Toggle Outline")
                    .accessibilityLabel("Toggle Outline")
                }
            }
        }
    }

    @ViewBuilder
    private var sidebar: some View {
        if let tree = workspace.tree {
            FileTreeView(root: tree, selection: selectionBinding)
        } else {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch workspace.documentState {
        case .empty:
            placeholder(symbol: "doc.text", text: "Select a file to read")
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded(let url, let parsed):
            ReaderView(url: url, parsed: parsed, selectedHeading: $selectedHeading)
        case .failed(let url, let message):
            LoadErrorView(url: url, message: message)
        }
    }

    private func placeholder(symbol: String, text: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 28))
                .foregroundStyle(.tertiary)
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var selectionBinding: Binding<URL?> {
        Binding(
            get: { workspace.selection },
            set: { url in
                if let url {
                    workspace.selectFile(url)
                }
            }
        )
    }

    private func panelPresented(_ panel: WorkspaceStore.ActivePanel) -> Binding<Bool> {
        Binding(
            get: {
                switch workspace.activePanel {
                case .file: return panel == .file
                case .folder: return panel == .folder
                case nil: return false
                }
            },
            set: { presented in
                if !presented {
                    workspace.activePanel = nil
                }
            }
        )
    }
}

/// Shown when the selected file can no longer be read.
private struct LoadErrorView: View {
    let url: URL
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 28))
                .foregroundStyle(.secondary)
            Text(url.lastPathComponent)
                .font(.headline)
            Text(message)
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
            Button("Reveal in Finder") {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
