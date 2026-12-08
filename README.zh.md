# ReadMarkd

一个用 SwiftUI 写的原生 macOS Markdown 阅读器。打开即读——没有 Electron、没有内嵌浏览器、没有后台辅助进程、不联网。

ReadMarkd 只做阅读器：文档以只读方式打开，用原生文本渲染，整个应用只有一个进程。

## 特性

- 原生文档应用：可从 Finder、最近打开的文件或打开面板打开 `.md`、`.markdown`、`.txt` 等文件。
- 原生渲染：SwiftUI `Text` + `AttributedString` 处理行内样式，不使用 `WKWebView`，不会产生 WebKit 内容进程。
- 大纲侧边栏：解析时顺手提取标题，点击即可跳转到对应位置。
- 覆盖 README 常用语法：ATX / Setext 标题、段落、粗体斜体、行内代码、链接、围栏代码块、引用、有序/无序列表、任务清单、分隔线、管道表格。
- 工具栏调整字号（`⌘-` / `⌘=`），退出后仍会记住。
- 跟随系统深浅色外观。
- 只读：`DocumentGroup(viewing:)` 不提供编辑和保存。
- 原生标签页：用 `⌘O` 继续打开文件，新文档会作为 macOS 窗口标签页加入当前窗口。点击标签、`Control-Tab` / `Control-Shift-Tab` 或窗口菜单都能切换。

## 标签页

ReadMarkd 直接使用 AppKit 原生文档标签页，而不是自己画一个 tab bar。应用启动时打开标签页开关：

```swift
NSWindow.allowsAutomaticWindowTabbing = true
UserDefaults.standard.set("always", forKey: "AppleWindowTabbingMode")
```

第二行是应用级设置，因此即使系统「打开文稿时首选标签页」设为「永不」或「仅全屏」，文稿也会以标签页打开。每个标签页本身仍是一个正常的文稿窗口，窗口恢复、关闭按钮、窗口菜单、把标签拖到另一个窗口等系统行为都保留。

## 为什么轻

- **单进程。** 不启动 XPC 服务、WebKit 内容进程、更新器或统计组件。
- **只解析一次。** 打开文档时把 Markdown 解析成块和 `AttributedString`；调整窗口大小或字号不会重新解析。
- **懒加载布局。** 使用 `LazyVStack`，只布局可见内容。
- **不联网。** 没有网络权限，运行时也没有任何请求。
- **没有定时器。** 空闲时 CPU 基本为零。

内存占用跟随文档本身，而不是浏览器内核。

## 构建

要求：macOS 14 及以上，Xcode 15+（或带 Swift 5.9+ 的 Command Line Tools）。

```sh
make app          # release 编译并组装 build/ReadMarkd.app
open build/ReadMarkd.app
```

运行解析器测试：

```sh
make test
```

安装时把 `build/ReadMarkd.app` 复制到 `/Applications` 即可。这个包使用 ad-hoc 签名；从 CI 下载的构建第一次打开需要右键 → 打开，或者执行：

```sh
xattr -dr com.apple.quarantine ReadMarkd.app
```

每次 push 都会在 macOS runner 上构建，并把 `ReadMarkd.app` 作为 workflow artifact 上传。

## 结构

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

文档模型是 `ReferenceFileDocument`（SwiftUI 没有 `ReadableDocument` 协议；只读文档组使用的是 `DocumentGroup(viewing:)` 和 `ReferenceFileDocumentConfiguration`）。`MarkdownDocument` 解码文件、解析一次并保存块模型。场景代码是：

```swift
DocumentGroup(viewing: MarkdownDocument.self) { configuration in
    ReaderView(document: configuration.document)
}
```

解析器放在 `ReadMarkdCore` 里，可以脱离应用单独测试。

## 限制

ReadMarkd 是阅读工具，不是完整 Markdown 实现：

- 不加载、不显示图片。
- 原始 HTML 按文本处理。
- 代码块只有等宽字体，没有语法高亮。
- 不支持脚注、定义列表等 CommonMark 扩展。
- 链接用系统默认浏览器打开，相对链接交给系统解析。

## 许可证

MIT，见 [LICENSE](LICENSE)。
