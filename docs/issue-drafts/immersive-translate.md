# Immersive Translate issue draft

Target: https://github.com/immersive-translate/immersive-translate/issues/new/choose
Title: [Bug]: 全新 Firefox profile 空载时扩展进程占用约 188MB + 359MB (v1.35.4)
Submitted: https://github.com/immersive-translate/immersive-translate/issues/4169

---

### 插件版本号 | Version

1.35.4

### 翻译引擎 | Translation Engine

未使用翻译（空载测试，默认设置）

### 平台 | Platform

macOS

### 浏览器 | Browsers

Firefox

### 插件类型 | Extension Type

浏览器插件 | Browser Extension

### 请描述这个Bug | Describe the bug

在全新的 Firefox 162.0.2 profile 里**只安装 Immersive Translate 1.35.4**，打开
`about:blank` 空载 20 秒后：

- 共享扩展进程（`remoteType=extension`）占用 **188 MB**
- 另一个子进程（`5 tab`）占用 **359 MB**
- 合计约 **547 MB** `phys_footprint`（Activity Monitor 的“内存”列与
  `about:processes` 的内存列使用同一指标）

无第三方扩展的基线是 56–60 MB；其他扩展单独测试大多在 60–86 MB，只有 Immersive
Translate 在没有任何页面的情况下出现两个 100+ MB 进程。20–120 秒时间序列没有
单调上涨，不像是典型泄漏，更像空载基线就很高。

Firefox 目前所有扩展共享同一个扩展进程（`dom.ipc.processCount.extension=1`），
`about:processes` 只显示一行聚合的 `Extensions (pid)`，所以也无法从进程层面区分是哪个扩展。

复现仓库（脚本 + 原始数据）：https://github.com/yxxbc/firefox-ext-memory-repro

### 出现问题的网址 | URL

`about:blank` / 无页面（空载即出现）

### 重现步骤 | To Reproduce

1. 新建一个全新的 Firefox 162.0.2 profile。
2. 只把 `{5efceaa7-f3a2-4e59-a54b-85319448e305}.xpi`（1.35.4）放进 `profile/extensions/`。
3. 启动 Firefox headless（`--headless --no-remote --profile <profile>`）；仓库脚本：
   `scripts/probe.sh immersive 20 <xpi>`。
4. 20 秒后 `footprint -p <pid>` 或 `about:processes` 查看扩展进程 → 188 MB + 359 MB。

### 补充说明 | Additional context

- Firefox 162.0.2, build 20261218144139, macOS 27.3.1 (26C91), arm64
- 测量：`/usr/bin/footprint -p <pid>` 的 `phys_footprint`
- 数据：`data/per-extension-raw.csv`（Immersive Translate 行 188 MB + 359 MB）
- 相关（不同现象）：#3262（content_script 字符串消息）、#4118（Canvas PDF 内存暴涨）
