# ReadMarkd

A small, native macOS Markdown reader built with SwiftUI. Open a file and read it — no Electron, no embedded browser, no helper processes, no network.

ReadMarkd is deliberately a reader: it opens documents as read-only, renders them with native text, and keeps the whole app to one process.

## Features

- Document-based: opens `.md`, `.markdown`, `.txt`, and related files from Finder, Open Recent, or the Open dialog.
- Native rendering: SwiftUI `Text` with `AttributedString` inline styling. No `WKWebView`, so no WebKit content process.
- Outline sidebar: headings are extracted during parsing; selecting one scrolls the reader to it.
- Markdown subset that matters for READMEs: ATX and Setext headings, paragraphs, emphasis, inline code, links, fenced code blocks, block quotes, ordered and unordered lists, task list checkboxes, thematic breaks, and pipe tables.
- Text size controls in the toolbar (`⌘-` / `⌘=`), remembered across launches.
- Follows the system appearance; no custom theming layer.
- Read-only: the viewer document group does not expose editing or saving.
- Native tabs: open as many files as you like with `⌘O`; each document joins the current window as a macOS window tab. Switch by clicking a tab, `Control-Tab` / `Control-Shift-Tab`, or the Window menu.

## Tabs

ReadMarkd uses AppKit's native document tabs rather than a hand-built tab bar. The app opts into tabbing at launch:

```swift
NSWindow.allowsAutomaticWindowTabbing = true
UserDefaults.standard.set("always", forKey: "AppleWindowTabbingMode")
```

The second line is app-scoped, so documents open as tabs even when the system-wide "Prefer tabs when opening documents" setting is "Never" or "In Full Screen". Each tab is a normal document window, so window restoration, the tab close button, the Window menu, and dragging tabs between windows all keep working.

## Why it stays light

- **One process.** The app does not spawn XPC services, WebKit content processes, updaters, or analytics helpers.
- **Parse once.** The Markdown is decoded and parsed into blocks and `AttributedString` runs when the document opens. Resizing the window or changing text size never re-parses the file.
- **Lazy layout.** Blocks are rendered in a `LazyVStack`, so only visible text is laid out.
- **No network.** There are no networking entitlements and no requests at runtime.
- **No timers.** Idle CPU is effectively zero.

Memory use tracks the size of the opened document, not a browser engine.

## Build

Requirements: macOS 14 or later, Xcode 15+ (or Command Line Tools with Swift 5.9+).

```sh
make app          # compiles release and assembles build/ReadMarkd.app
open build/ReadMarkd.app
```

Run the parser tests with:

```sh
make test
```

To install, copy `build/ReadMarkd.app` to `/Applications`. The bundle is ad-hoc signed; a build downloaded from CI needs a right-click → Open the first time, or:

```sh
xattr -dr com.apple.quarantine ReadMarkd.app
```

Every push builds the app on a macOS runner and uploads `ReadMarkd.app` as a workflow artifact.

## How it is put together

```
Sources/
  ReadMarkdCore/        Markdown parser, block model, no SwiftUI dependency
  ReadMarkd/            SwiftUI app, document model, native views
Tests/
  ReadMarkdCoreTests/   Parser tests
Resources/
  Info.plist            App bundle metadata and Markdown document types
scripts/
  build-app.sh          swift build + .app assembly
```

The document model is a `ReferenceFileDocument` — the read-only protocol family SwiftUI provides for reference-type documents. (There is no `ReadableDocument` protocol in SwiftUI; `DocumentGroup(viewing:)` uses `ReferenceFileDocumentConfiguration`.) `MarkdownDocument` decodes the file, parses it once, and stores the resulting blocks. The scene is:

```swift
DocumentGroup(viewing: MarkdownDocument.self) { configuration in
    ReaderView(document: configuration.document)
}
```

`DocumentGroup(viewing:)` gives the app the native Open dialog, recent documents, and document windows without any editing UI. The parser lives in `ReadMarkdCore` so it can be tested without launching the app.

## Limits

ReadMarkd is a reading tool, not a full Markdown implementation:

- Images are not loaded or displayed.
- Raw HTML is treated as text.
- Code blocks are monospaced but not syntax highlighted.
- Footnotes, definition lists, and other CommonMark extensions are not supported.
- Links open in the default browser; relative links are resolved by the system.

## License

MIT. See [LICENSE](LICENSE).
