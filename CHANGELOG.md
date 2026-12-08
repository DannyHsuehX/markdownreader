# Changelog

All notable changes to ReadMarkd are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.1.0] - 2026-12-08

### Added

- Native macOS window tabs: opening another document adds it as a tab in the current window.
- An app-scoped tabbing preference so documents open as tabs even when the system prefers separate windows.

### Changed

- App version bumped to 1.1.0.

## [1.0.0] - 2026-12-07

### Added

- Initial release: a native SwiftUI Markdown reader with an outline sidebar, fenced code blocks, block quotes, ordered and unordered lists, task list checkboxes, pipe tables, links, and persistent text size.
- Read-only document group built on `ReferenceFileDocument`.
- Parser tests and a macOS CI build.
