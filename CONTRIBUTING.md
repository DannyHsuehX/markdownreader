# Contributing to ReadMarkd

Thanks for looking at the project. ReadMarkd is deliberately small: a native, read-only Markdown reader for macOS. Changes that keep it small, fast, and native are the easiest to accept.

## Before changing code

Read the [README](README.md), especially "Why it stays light" and "Limits". The project intentionally avoids:

- Web views, embedded browsers, and JavaScript runtimes
- Network access, telemetry, and third-party SDKs
- Background helpers, updaters, and analytics daemons
- Editing and saving features

Keep `Sources/ReadMarkdCore` free of SwiftUI. The parser is a plain Swift module so it can be tested without launching the app. If you change parsing or rendering behavior, add or update a test in `Tests/ReadMarkdCoreTests`.

## Build and test

Requirements: macOS 14 or later, Xcode 15+ (or Command Line Tools with Swift 5.9+).

```sh
make test     # parser tests
make app      # release build + build/ReadMarkd.app
open build/ReadMarkd.app
```

To check the exact CI commands, see [`.github/workflows/build.yml`](.github/workflows/build.yml). CI runs `swift test`, `make app`, and `plutil -lint` on the app's `Info.plist`.

## Pull requests

- Keep each pull request to one logical change.
- Describe the user-visible behavior and why it belongs in a reader.
- Include the commands you ran (`make test`, `make app`) in the description.
- Update `README.md`, `README.zh.md`, and `CHANGELOG.md` when a change is user-visible.
- For UI changes, include a before/after screenshot when possible.
- Keep comments about contracts and non-obvious behavior, not a line-by-line narration.

## Bug reports

Use the bug report issue form. Include:

- macOS version
- ReadMarkd version (from the release tag or **ReadMarkd > About ReadMarkd**)
- Steps to reproduce
- A minimal Markdown snippet when the problem is rendering-related

## Style

- Swift 5.9 language mode, macOS 14 deployment target.
- Follow the existing file organization and naming.
- New Swift files end with one trailing newline; no tabs in Markdown.
- Be respectful. This is a small project maintained in spare time, and reports written in good faith are always welcome.
