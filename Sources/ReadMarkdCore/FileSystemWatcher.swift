import Foundation

/// Watches files and directories with `DispatchSource` file-system object
/// sources. Events are delivered on a private serial queue; the watcher is
/// safe to use from any thread.
public final class FileSystemWatcher: @unchecked Sendable {
    public enum FileEvent: Sendable {
        /// The file's contents changed.
        case modified
        /// The file was renamed, moved, or deleted.
        case movedOrDeleted
    }

    private let queue = DispatchQueue(label: "readmarkd.filewatcher")
    private let lock = NSLock()
    private var sources: [URL: DispatchSourceFileSystemObject] = [:]

    public init() {}

    /// Fires when entries inside `url` are added, removed, or renamed.
    /// Watching is best-effort: a directory that cannot be opened is skipped.
    public func watchDirectory(at url: URL, onEvent: @escaping @Sendable (URL) -> Void) {
        watch(url: url, events: [.write, .rename, .delete]) { _ in onEvent(url) }
    }

    /// Fires when the file at `url` is modified, renamed, moved, or deleted.
    public func watchFile(at url: URL, onEvent: @escaping @Sendable (FileEvent) -> Void) {
        watch(url: url, events: [.write, .extend, .rename, .delete]) { event in
            if event.contains(.rename) || event.contains(.delete) {
                onEvent(.movedOrDeleted)
            } else {
                onEvent(.modified)
            }
        }
    }

    /// Stops watching a single url.
    public func remove(at url: URL) {
        lock.lock()
        let source = sources.removeValue(forKey: url)
        lock.unlock()
        source?.cancel()
    }

    /// Stops all watches and releases every file descriptor.
    public func removeAll() {
        lock.lock()
        let all = Array(sources.values)
        sources.removeAll()
        lock.unlock()
        all.forEach { $0.cancel() }
    }

    deinit {
        removeAll()
    }

    private func watch(
        url: URL,
        events: DispatchSource.FileSystemEvent,
        handler: @escaping @Sendable (DispatchSource.FileSystemEvent) -> Void
    ) {
        let descriptor = open(url.path, O_EVTONLY)
        guard descriptor >= 0 else { return }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor,
            eventMask: events,
            queue: queue
        )
        source.setEventHandler { handler(source.data) }
        source.setCancelHandler { close(descriptor) }

        lock.lock()
        let replaced = sources.updateValue(source, forKey: url)
        lock.unlock()

        // Cancel the previous watch only after the new one is installed so
        // the url is never unobserved.
        replaced?.cancel()
        source.resume()
    }
}
