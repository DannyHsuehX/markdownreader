import ReadMarkdCore
import Foundation

/// Owns the open workspace: the file tree in the sidebar, the current
/// selection, and the parsed document shown in the reading pane.
///
/// Scanning and parsing run off the main actor; the tree and document swap
/// in atomically when ready so the UI never shows a half-loaded state.
@MainActor
final class WorkspaceStore: ObservableObject {
    /// What the window currently shows.
    enum Content: Equatable {
        case empty
        case singleFile(URL)
        case folder(URL)
    }

    /// Load state of the document in the reading pane.
    enum DocumentState {
        case empty
        case loading(URL)
        case loaded(URL, ParsedDocument)
        case failed(URL, String)

        var parsed: ParsedDocument? {
            guard case .loaded(_, let parsed) = self else { return nil }
            return parsed
        }

        var url: URL? {
            switch self {
            case .empty: return nil
            case .loading(let url), .loaded(let url, _), .failed(let url, _): return url
            }
        }
    }

    /// Which open panel the window should present, if any.
    enum ActivePanel {
        case file
        case folder
    }

    @Published private(set) var content: Content = .empty
    @Published private(set) var tree: FileNode?
    @Published private(set) var selection: URL?
    @Published private(set) var documentState: DocumentState = .empty
    @Published var activePanel: ActivePanel?

    private let scanner = FileTreeScanner()
    private let loader = MarkdownFileLoader()
    private let watcher = FileSystemWatcher()

    private var refreshTask: Task<Void, Never>?
    private var reloadTask: Task<Void, Never>?
    private var loadGeneration = 0
    private var watchedDirectories: Set<URL> = []
    private var watchedFile: URL?

    private static let watchedDirectoryLimit = 500
    private static let rootDefaultsKey = "workspaceRootPath"
    private static let kindDefaultsKey = "workspaceContentKind"
    private static let selectionDefaultsKey = "workspaceSelectedFilePath"

    // Opening

    /// Routes a url from the open panel or Finder to the right workspace
    /// mode based on whether it is a directory.
    func open(url: URL) {
        let isDirectory = (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory ?? false
        if isDirectory {
            openFolder(at: url)
        } else {
            openSingleFile(at: url)
        }
    }

    func openFolder(at url: URL) {
        content = .folder(url)
        selection = nil
        documentState = .empty
        updateFileWatch(for: nil)
        tree = nil
        rescan()
        persist()
    }

    func openSingleFile(at url: URL) {
        content = .singleFile(url)
        selection = nil
        documentState = .empty
        tree = FileNode(
            url: url.deletingLastPathComponent(),
            name: url.deletingLastPathComponent().lastPathComponent,
            kind: .folder,
            children: [FileNode(url: url, name: url.lastPathComponent, kind: .markdown)]
        )
        watchedDirectories.forEach { watcher.remove(at: $0) }
        watchedDirectories = []
        selectFile(url)
        persist()
    }

    // Selection

    func selectFile(_ url: URL) {
        guard selection != url else { return }
        selection = url
        updateFileWatch(for: url)
        loadDocument(at: url, silent: false)
        persist()
    }

    // Refreshing

    /// Re-scans the folder tree, keeping the current tree visible until the
    /// new one is ready.
    func refreshTree() {
        rescan()
    }

    private func rescan() {
        guard case .folder(let root) = content else { return }
        let scanner = self.scanner
        Task.detached {
            let result = Result { try scanner.scan(root: root) }
            await self.finishRescan(root: root, result: result)
        }
    }

    private func finishRescan(root: URL, result: Result<FileNode, Error>) {
        guard case .folder(let current) = content, current == root else { return }
        guard let newTree = try? result.get() else { return }
        tree = newTree
        rebuildDirectoryWatches(with: newTree)
        if let selection, !newTree.contains(url: selection) {
            self.selection = nil
            updateFileWatch(for: nil)
            documentState = .failed(selection, "This file was moved or deleted.")
        }
    }

    // Document loading

    private func loadDocument(at url: URL, silent: Bool) {
        loadGeneration += 1
        let generation = loadGeneration
        if !silent {
            documentState = .loading(url)
        }
        let loader = self.loader
        Task.detached {
            let result = Result { try loader.load(url: url) }
            await self.finishLoad(url: url, generation: generation, silent: silent, result: result)
        }
    }

    private func finishLoad(url: URL, generation: Int, silent: Bool, result: Result<ParsedDocument, Error>) {
        guard generation == loadGeneration, selection == url else { return }
        switch result {
        case .success(let parsed):
            documentState = .loaded(url, parsed)
        case .failure:
            documentState = .failed(
                url,
                silent ? "This file was moved or deleted." : "The file could not be read."
            )
        }
    }

    // File watching

    private func updateFileWatch(for url: URL?) {
        if let old = watchedFile, old != url {
            watcher.remove(at: old)
        }
        watchedFile = url
        if let url {
            watcher.watchFile(at: url) { [weak self] event in
                Task { @MainActor in
                    self?.handleFileEvent(event, for: url)
                }
            }
        }
    }

    private func handleFileEvent(_ event: FileSystemWatcher.FileEvent, for url: URL) {
        guard selection == url else { return }
        // Both modification and rename/delete end in a reload: editors that
        // save atomically replace the file, so retry by path after a short
        // debounce before declaring it gone.
        scheduleReload()
    }

    private func scheduleReload() {
        reloadTask?.cancel()
        reloadTask = Task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard !Task.isCancelled, let url = selection else { return }
            loadDocument(at: url, silent: true)
        }
    }

    private func rebuildDirectoryWatches(with tree: FileNode) {
        let directories = Set(tree.flattened.filter { $0.kind == .folder }.map(\.url))
        let target = directories.count > Self.watchedDirectoryLimit ? [tree.url] : directories
        for url in watchedDirectories.subtracting(target) {
            watcher.remove(at: url)
        }
        for url in target {
            watcher.watchDirectory(at: url) { [weak self] _ in
                Task { @MainActor in
                    self?.scheduleRefresh()
                }
            }
        }
        watchedDirectories = target
    }

    private func scheduleRefresh() {
        refreshTask?.cancel()
        refreshTask = Task {
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard !Task.isCancelled else { return }
            self.rescan()
        }
    }

    // Open panels

    func requestOpenFile() {
        activePanel = .file
    }

    func requestOpenFolder() {
        activePanel = .folder
    }

    // Persistence

    /// Reopens the workspace saved the last time the app quit, if the paths
    /// still exist.
    func restoreLastWorkspace() {
        guard content == .empty else { return }
        let defaults = UserDefaults.standard
        guard let path = defaults.string(forKey: Self.rootDefaultsKey) else { return }
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) else { return }
        let url = URL(fileURLWithPath: path)

        if isDirectory.boolValue {
            openFolder(at: url)
            guard let selectionPath = defaults.string(forKey: Self.selectionDefaultsKey),
                  FileManager.default.fileExists(atPath: selectionPath) else { return }
            selectFile(URL(fileURLWithPath: selectionPath))
        } else {
            openSingleFile(at: url)
        }
    }

    private func persist() {
        let defaults = UserDefaults.standard
        switch content {
        case .empty:
            defaults.removeObject(forKey: Self.rootDefaultsKey)
            defaults.removeObject(forKey: Self.kindDefaultsKey)
        case .singleFile(let url):
            defaults.set(url.path, forKey: Self.rootDefaultsKey)
            defaults.set("file", forKey: Self.kindDefaultsKey)
        case .folder(let url):
            defaults.set(url.path, forKey: Self.rootDefaultsKey)
            defaults.set("folder", forKey: Self.kindDefaultsKey)
        }
        defaults.set(selection?.path, forKey: Self.selectionDefaultsKey)
    }
}
