# ReadMarkd

[![Build](https://github.com/DannyHsuehX/markdownreader/actions/workflows/build.yml/badge.svg)](https://github.com/DannyHsuehX/markdownreader/actions/workflows/build.yml)
[![Release](https://img.shields.io/github/v/release/DannyHsuehX/markdownreader?display_name=tag)](https://github.com/DannyHsuehX/markdownreader/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey.svg)](#系统要求)

[English](README.md) | 中文

一个用 SwiftUI 写的原生 macOS Markdown 阅读器。打开即读——没有 Electron、没有内嵌浏览器、没有后台辅助进程、不联网。

ReadMarkd 只做阅读器：文档以只读方式打开，用原生文本渲染，整个应用只有一个进程。

## 状态

ReadMarkd 是个人项目，业余时间维护。欢迎提交 bug 和范围明确的 PR；提交改动前请先看 [CONTRIBUTING.md](CONTRIBUTING.md)。

## 安装

### 下载

从 [最新 Release](https://github.com/DannyHsuehX/markdownreader/releases/latest) 下载 `ReadMarkd.app.zip`，解压后把 `ReadMarkd.app` 拖到 `/Applications`。

Release 构建在 GitHub 的 Apple Silicon macOS runner 上生成。Intel Mac 请从源码构建。

应用使用 ad-hoc 签名，没有做公证。第一次打开需要右键点击应用并选择「打开」，或者执行：

```sh
xattr -dr com.apple.quarantine ReadMarkd.app
```

### 从源码构建

要求：macOS 14 及以上，Xcode 15+（或带 Swift 5.9+ 的 Command Line Tools）。

```sh
make app
open build/ReadMarkd.app
```

`make app` 会做 release 编译并组装 `build/ReadMarkd.app`；运行测试用 `make test`。

## 使用

- 从 Finder、**文件 > 打开**（`⌘O`）或**最近打开**打开 `.md`、`.markdown`、`.txt` 等文件。
- 已经打开文档时再打开一个文件，新文档会作为 macOS 原生标签页加入当前窗口。用标签栏、`Control-Tab` / `Control-Shift-Tab` 或窗口菜单切换。
- 左侧大纲列出标题，点击即可跳转；想加宽阅读区时可以从工具栏隐藏侧边栏。
- 用 `⌘-` / `⌘=` 调整字号，设置会跨启动保留。
- 链接用系统默认浏览器打开；ReadMarkd 不编辑、不保存文档。

## 特性

- 原生渲染：SwiftUI `Text` + `AttributedString` 处理行内样式，不使用 `WKWebView`，不会产生 WebKit 内容进程。
- 覆盖 README 和笔记常用语法：ATX / Setext 标题、段落、粗体斜体、行内代码、链接、围栏代码块、引用、有序/无序列表、任务清单、分隔线、管道表格。
- 大纲导航、原生文档标签页、跟随系统深浅色、字号持久化。
- 只读文档组：没有编辑、保存，也不会误写文件。

## 为什么轻

- **单个应用进程。** 不打包辅助进程、WebKit 内容进程、更新器或统计组件。系统文件选择面板由 macOS 提供，和任何 AppKit 应用一样。
- **只解析一次。** 打开文档时把 Markdown 解析成块和 `AttributedString`；调整窗口大小或字号不会重新解析。
- **懒加载布局。** 使用 `LazyVStack`，只布局可见内容。
- **不联网。** 应用里没有网络代码、统计 SDK 或第三方 SDK。
- **没有定时器。** 空闲时 CPU 基本为零。

内存占用跟随文档本身，而不是浏览器内核。

## 系统要求

- macOS 14 Sonoma 及以上
- Apple Silicon 或 Intel Mac；预编译 Release 是 Apple Silicon 版本，Intel Mac 请从源码构建
- 构建需要 Xcode 15+，或带 Swift 5.9+ 的 Command Line Tools

## 构建与测试

```sh
make app          # release 编译并生成 build/ReadMarkd.app
make test         # 解析器测试
make clean        # 清理构建产物
```

每次 push 都会在 macOS runner 上运行 `swift test`、构建并校验 app bundle，并把 `ReadMarkd.app` 作为 workflow artifact 上传。推送 `v*` 标签还会发布带 `ReadMarkd.app.zip` 的 GitHub Release。

## 目录结构

```
Sources/
  ReadMarkdCore/        Markdown 解析器、块模型，不依赖 SwiftUI
  ReadMarkd/            SwiftUI 应用、文档模型、原生视图
Tests/
  ReadMarkdCoreTests/   解析器测试
Resources/
  Info.plist            应用包元数据与 Markdown 文档类型
scripts/
  build-app.sh          swift build + 组装 .app
```

## 实现方式

文档模型是 `ReferenceFileDocument`。`MarkdownDocument` 解码文件、解析一次，并保存块模型和大纲。场景代码：

```swift
DocumentGroup(viewing: MarkdownDocument.self) { configuration in
    ReaderView(document: configuration.document)
}
```

`DocumentGroup(viewing:)` 提供原生打开面板、最近文档、文档窗口和只读语义，不需要编辑界面。行内 Markdown 解析成 `AttributedString`；块级 Markdown 由 `ReadMarkdCore` 里的解析器处理，这一层不依赖 SwiftUI，并且有测试覆盖。

## 限制

ReadMarkd 是阅读工具，不是完整 Markdown 实现：

- 不加载、不显示图片。
- 原始 HTML 按文本处理。
- 代码块只有等宽字体，没有语法高亮。
- 不支持脚注、定义列表等 CommonMark 扩展。
- 链接用系统默认浏览器打开，相对链接交给系统解析。

## 隐私

ReadMarkd 没有网络代码、统计或第三方 SDK。它把字号和标签页偏好保存在应用偏好设置里；macOS 还会维护最近文档和窗口恢复状态。点击链接时由系统默认浏览器发起请求，ReadMarkd 本身不联网。

## 参与贡献

构建命令、代码边界和 PR 要求见 [CONTRIBUTING.md](CONTRIBUTING.md)。Bug 和功能请求使用 `.github/ISSUE_TEMPLATE` 里的表单。

## 变更记录

见 [CHANGELOG.md](CHANGELOG.md)。

## 许可证

MIT，见 [LICENSE](LICENSE)。

## 致谢

使用 SwiftUI、AppKit 和 Foundation 的 `AttributedString` 构建。SF Symbols 由 macOS 提供。ReadMarkd 与 Apple 没有关联。
