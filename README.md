# Firefox extension-process memory reproduction

**TL;DR (English):** On Firefox 162.0.2 (macOS arm64), the extension process can hold
~0.8–1.7 GB of physical memory when three heavyweight extensions are installed
(AdGuard AdBlocker, uBlock Origin, Immersive Translate). This repo reproduces that in
fresh, isolated profiles and records the measurements. In the time series there is no
monotonic growth (memory peaks and then partially recovers), so the data does **not**
show a Firefox memory leak — it shows aggregate baseline memory of the extension set.
The Chrome installation used for comparison had none of these three extensions, so the
comparison was not like-for-like.

---

## 环境 / Environment

- macOS 27.3.1 (26C91), arm64, 16 GB RAM
- Mozilla Firefox 162.0.2, build 20261218144139
- 测量口径：`/usr/bin/footprint -p <pid>` 的 `phys_footprint`（**不是** RSS；macOS 的
  RSS 会把跨进程共享页重复计入每个进程）
- 隔离方式：全新临时 profile + `--headless --no-remote`，不影响正在运行的 Firefox
- 测试日期：2026-12-27

## 方法 / Method

每个测试都创建全新 profile（`.work/<name>/profile`），把待测 `.xpi` 复制到
`profile/extensions/`，写一份清理过的 `user.js`（关闭更新/遥测、空启动页、
`extensions.webextensions.remote=true`），然后启动 headless Firefox，等待指定秒数，
用 `footprint` 逐个测子进程的物理占用。脚本结束只清理自己启动的 pid 及其子进程。

- `scripts/probe.sh NAME WAIT_SECONDS [XPI ...]` — 单次测量
- `scripts/timeseries.sh NAME "20 40 60 90 120" [XPI ...]` — 多次采样
- 输出写入 `.work/`（gitignored）；`scripts/probe.sh` 会追加 `.work/results.csv`

基线（无第三方扩展）：扩展进程 56–60 MB（不同次运行有波动）；其余子进程 24–61 MB。

## 复现步骤 / Reproduce

```bash
# 1) 找到测试所用 profile 里已安装的 xpi（把路径换成你自己的）
EXT_DIR="$HOME/Library/Application Support/Firefox/Profiles/pmfo2v0f.default-release/extensions"

# 2) 无扩展基线
scripts/probe.sh baseline 20

# 3) 单扩展：逐个跑 data/extensions-used.txt 里的 10 个扩展（每个 20s，约 4 分钟）
while IFS= read -r f; do
  scripts/probe.sh "single-$(basename "$f" .xpi)" 20 "$EXT_DIR/$f"
done < data/extensions-used.txt

# 4) 全部扩展的时间序列（20/40/60/90/120s）
XPI_ARGS=()
while IFS= read -r f; do XPI_ARGS+=("$EXT_DIR/$f"); done < data/extensions-used.txt
scripts/timeseries.sh all-extensions "20 40 60 90 120" "${XPI_ARGS[@]}"
```

依赖只有 macOS 自带 `bash`、`ps`、`/usr/bin/footprint`、`python3`。

## 结果 1 — 单扩展隔离测量（wait=20s，一个 profile 只装一个扩展）

扩展进程对应输出里的第一个子进程（tag `1 tab`；无扩展基线 56 MB）。表中“额外进程”
指除扩展进程外、相对基线额外 ≥60 MB 的子进程。

| 扩展 | 版本 | 扩展进程 | 额外占用进程 |
|---|---|---|---|
| uBlock Origin | 1.78.2 | **329 MB** | — |
| AdGuard AdBlocker | 5.6.2.9 | **298 MB** | 235 MB (`5 tab`) |
| Immersive Translate | 1.35.4 | **188 MB** | 359 MB (`5 tab`) |
| uBlacklist | 10.1.3 | 86 MB | — |
| Tampermonkey | 5.5.1 | 72 MB | 74 MB (`5 tab`), 62 MB (`6 tab`) |
| Violentmonkey | 2.50.0 | 65 MB | — |
| WebRTC Control | 0.3.5 | 61 MB | — |
| YouTube High Definition | 118.0.9 | 60 MB | 77 MB (`4 tab`), 82 MB (`6 tab`) |
| AdBlocker for YouTube™ | 0.5.4 | 60 MB | — |
| MARGIN for Bilibili | 0.70.56 | 59 MB | — |
| （无扩展基线） | — | 56–60 MB | — |

原始逐进程数据见 `data/per-extension-raw.csv` 与
`data/raw/scan-all-extensions.log`。

> 备注：同一扩展的两次测量（uBlock Origin 首次 271 MB、第二次 329 MB）有波动，属于
> 正常 GC/启动阶段差异。

## 结果 2 — 组合安装（wait=30s）

| 组合 | 主要子进程（phys_footprint） |
|---|---|
| uBlock Origin + AdGuard | 576 MB (`1 tab`) + 219 MB (`5 tab`) |
| uBlock + AdGuard + Immersive Translate | 557 MB + 309 MB + 333 MB |

明细见 `data/combo-runs.md`。

## 结果 3 — 全部 10 个扩展的时间序列（headless，全新 profile）

| 时间 | 所有子进程合计 | 主要子进程 |
|---|---|---|
| 20 s | 899 MB | 343, 61, 277 |
| 40 s | 1245 MB | 374, 72, 209, 195, 200 |
| 60 s | 1671 MB | 546, 177, 184, 178, 344 |
| 90 s | 1527 MB | 449, 180, 165, 147, 343 |
| 120 s | 1448 MB | 408, 178, 154, 146, 319 |

从 60s 到 120s 内存是**下降**的（1671 → 1527 → 1448 MB），扩展进程本身在
343 → 546 → 408 MB 间波动。没有持续单调上涨 → 这份数据不支持“泄漏”结论，更像
Firefox 惰性 GC：内存充足时不压缩，之后部分回收。数据见
`data/timeseries-all-extensions.csv`。

## 结果 4 — 真实 profile 侧观察（非隔离，动机来源）

用户在 about:processes 的截图里看到 `扩展 (1489)` 为 836 MB（同期 Firefox 主进程
415 MB、GitHub 标签 326 MB、Google 标签 220 MB）。对 PID 1489 的 `footprint`：
19:37 物理占用 947.7 MB（峰值 1.1 GB），19:46 降到 779 MB；RSS 1024032 → 984352 →
788544 KB；CPU 0–0.5% 空闲、无网络连接。同一会话内**没有持续增长**。

Chrome 同一时刻：21 个进程合计物理占用约 1.66 GB，7 个渲染进程最大 383 MB；Chrome
安装的扩展只有 Tampermonkey、WebRTC Control、Cookie 管理器、有道灵动翻译等轻量扩展，
**没有** AdGuard、uBlock Origin、Immersive Translate。

完整记录见 `data/real-profile-observations.md`。

## 问题归属：扩展还是 Firefox 源码？ / Attribution

- **直接来源在扩展侧**：隔离 profile 里不装扩展时扩展进程是 56–60 MB；装上
  uBlock Origin / AdGuard AdBlocker / Immersive Translate 后单个就达到 300–550 MB
  （含各自的额外子进程）。这些内存是扩展自己的 background 页与数据结构占用的，
  不是 Firefox 引擎泄漏。
- **Firefox 侧体现在设计/可观测性上**：所有扩展共享同一个远程扩展进程，
  about:processes 只给出一行聚合的“扩展”，不按扩展分摊内存，也没有针对扩展进程的
  主动回收/限额。这解释了为什么看起来像“Firefox 吃内存”，也导致仅靠进程视角无法
  定位到具体扩展。如果向 Mozilla 报 bug，这是合适的切入点，但它不是已证实的内存泄漏。
- **尚未定位到可修的源码 bug**：目前没有证据表明某个扩展的代码在泄漏，也没有证据
  表明 Firefox 源码存在泄漏；若要进一步判断，需要用 DevTools 的 Memory 面板对每个
  扩展的 background 页做堆分析/快照对比。

## 结论与限制 / Conclusion & limitations

1. 这不是 Firefox 引擎内存泄漏：真实 profile 与隔离测试中内存都没有单调上涨，
   且会部分回落。
2. 高占用主要来自扩展集合叠加：AdGuard + uBlock Origin + Immersive Translate
   在隔离环境就能稳定贡献 0.8–1.7 GB，且它们与其余扩展共享同一个 Firefox 扩展进程
   （about:processes 只显示一个“扩展”行）。
3. “Firefox 比 Chrome 占内存”这个对比受扩展集合影响很大；本机 Chrome 没有上述三个
   重型扩展。
4. 限制：隔离测量使用 headless + 全新 profile，没有真实 profile 里已持久化的过滤列表
   存储（本机 AdGuard 28 MB、uBlock Origin 34 MB），所以真实使用会更高；所有内存值
   均为同一 macOS 版本上的 `phys_footprint`，跨系统横向比较请小心。

## 仓库文件

- `scripts/lib.sh` — 公共函数（隔离 profile 启动、footprint 解析、清理）
- `scripts/probe.sh` — 单次测量
- `scripts/timeseries.sh` — 时间序列采样
- `data/extensions-used.txt` — 本轮测试的 10 个 xpi 文件名
- `data/per-extension-raw.csv` — 单扩展扫描逐进程数据
- `data/raw/scan-all-extensions.log` — 单扩展扫描原始输出
- `data/combo-runs.md` — 组合安装结果
- `data/timeseries-all-extensions.csv` — 全部扩展时间序列
- `data/real-profile-observations.md` — 真实 profile 波动数据与 Chrome 对比记录
