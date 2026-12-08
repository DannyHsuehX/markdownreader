# ReadMarkd

[![Build](https://github.com/DannyHsuehX/markdownreader/actions/workflows/build.yml/badge.svg)](https://github.com/DannyHsuehX/markdownreader/actions/workflows/build.yml)
[![Release](https://img.shields.io/github/v/release/DannyHsuehX/markdownreader?display_name=tag)](https://github.com/DannyHsuehX/markdownreader/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey.svg)](#requirements)

English | [中文](README.zh.md)

A small, native macOS Markdown reader built with SwiftUI. Open a file and read it — no Electron, no embedded browser, no helper processes, no network.

ReadMarkd is deliberately a reader: documents open read-only, render with native text, and the whole app stays in one process.

## Status

ReadMarkd is a personal project, maintained in spare time. Bug reports and focused pull requests are welcome; see [CONTRIBUTING.md](CONTRIBUTING.md) before sending a change.

## Install

### Download

Download `ReadMarkd.app.zip` from the [latest release](https://github.com/DannyHsuehX/markdownreader/releases/latest), unzip it, and move `ReadMarkd.app` to `/Applications`.

Release builds are produced on GitHub's Apple Silicon macOS runner. On an Intel Mac, build from source instead.

The app is ad-hoc signed, not notarized. On first launch, right-click the app and choose **Open**, or remove the quarantine flag:

```sh
xattr -dr com.apple.quarantine ReadMarkd.app
```

### Build from source

Requirements: macOS 14 or later, Xcode 15+ or Command Line Tools with Swift 5.9+.

```sh
make app
open build/ReadMarkd.app
```

`make app` compiles a release build and assembles `build/ReadMarkd.app`. Run the tests with `make test`.

## Usage

- Open `.md`, `.markdown`, `.txt`, and related files from Finder, **File > Open** (`⌘O`), or **Open Recent**.
- Open another file while one is already open and it joins the window as a native macOS tab. Switch with the tab bar, `Control-Tab` / `Control-Shift-Tab`, or the Window menu.
- The outline sidebar lists headings; select one to scroll to it. Hide the sidebar from the toolbar when you want a wider reading column.
- Use `⌘-` and `⌘=` to change text size. The setting is remembered between launches.
- Links open in the default browser. ReadMarkd does not edit or save documents.

## Features

- Native rendering: SwiftUI `Text` with `AttributedString` inline styling. No `WKWebView`, so no WebKit content process.
- Markdown subset for READMEs and notes: ATX and Setext headings, paragraphs, emphasis, inline code, links, fenced code blocks, block quotes, ordered and unordered lists, task list checkboxes, thematic breaks, and pipe tables.
- Outline navigation, native document tabs, system light/dark appearance, and persistent text size.
- Read-only document group: no editing, saving, or accidental writes.

## Why it stays light

- **Single app process.** ReadMarkd bundles no helpers, WebKit content process, updater, or analytics daemon. The system file picker is provided by macOS, as in any AppKit app.
- **Parse once.** The Markdown is decoded and parsed into blocks and `AttributedString` runs when the document opens. Resizing the window or changing text size never re-parses the file.
- **Lazy layout.** Blocks are rendered in a `LazyVStack`, so only visible text is laid out.
- **No network.** There is no network code, telemetry, or third-party SDK in the app.
- **No timers.** Idle CPU is effectively zero.

Memory use tracks the size of the opened document, not a browser engine.

## Requirements

- macOS 14 Sonoma or later
- Apple Silicon or Intel Mac; the prebuilt release is Apple Silicon, so Intel Macs should build from source
- To build: Xcode 15+ or Command Line Tools with Swift 5.9+

## Build and test

```sh
make app          # release build + build/ReadMarkd.app
make test         # parser tests
make clean        # remove build products
```

Every push runs `swift test`, builds the app bundle on a macOS runner, validates the bundle, and uploads `ReadMarkd.app` as a workflow artifact. Tags matching `v*` also publish a GitHub release with `ReadMarkd.app.zip`.

## Project layout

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

## How it works

The document model is a `ReferenceFileDocument`. `MarkdownDocument` decodes the file, parses it once, and stores the resulting blocks and outline. The scene is:

```swift
DocumentGroup(viewing: MarkdownDocument.self) { configuration in
    ReaderView(document: configuration.document)
}
```

`DocumentGroup(viewing:)` provides the native Open dialog, recent documents, document windows, and read-only semantics without an editing UI. Inline Markdown is parsed into `AttributedString`; block-level Markdown is handled by the parser in `ReadMarkdCore`, which has no SwiftUI dependency and is covered by tests.

## Limits

ReadMarkd is a reading tool, not a full Markdown implementation:

- Images are not loaded or displayed.
- Raw HTML is treated as text.
- Code blocks are monospaced but not syntax highlighted.
- Footnotes, definition lists, and other CommonMark extensions are not supported.
- Links open in the default browser; relative links are resolved by the system.

## Privacy

ReadMarkd has no network code, telemetry, or third-party SDKs. It stores the text size and tabbing preference in the app's preferences; macOS also maintains document recents and window restoration state. Links you click open in your default browser, so the network request is made by the browser, not by ReadMarkd.

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) for build commands, code boundaries, and pull request expectations. Bug reports and feature requests use the issue forms in `.github/ISSUE_TEMPLATE`.

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for release history.

## License

MIT. See [LICENSE](LICENSE).

## Acknowledgements

Built with SwiftUI, AppKit, and Foundation's `AttributedString`. SF Symbols are provided by macOS. ReadMarkd is not affiliated with Apple.
