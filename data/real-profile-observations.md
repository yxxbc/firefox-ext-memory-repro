# Real-profile observations (non-isolated)

Collected 2026-12-27 while the user's normal Firefox was running (not a fresh profile,
not headless). These observations motivated the isolated reproduction.

Environment:
- macOS 27.3.1 (26C91), arm64, 16 GB RAM, 72% memory free, swap 0
- Firefox 162.0.2, build 20261218144139, installed/updated 19:08, session started 19:16:41
- Extension files: uBlock0@raymondhill.net.xpi and @ublacklist.xpi were auto-updated at 19:08

about:processes (user screenshot):
  Firefox (1289)                415 MB
  https://github.com (1497)      326 MB
  https://google.com (1496)      220 MB
  Data Decoder (1479)             24 MB
  扩展 / Extensions (1489)       836 MB   <- highlighted by user
  GPU (1384)                     272 MB
  Tools / 工具 (1494)             25 MB
  About page (1478)               67 MB

Process 1489 (plugin-container, child of firefox 1289, extension process):
  - launched 19:16:58
  - RSS: 1024032 KB -> 984352 KB -> 788544 KB over ~30 min
  - `footprint -p 1489`: physical footprint 947.7 MB (peak 1.1 GB) at ~19:37;
    775 MB / phys_footprint 779 MB at ~19:46
  - CPU ~0.0-0.5% (idle), no active network connections
  - vmmap summary: writable regions written ~795 MB, resident ~861 MB
  - memory went DOWN over time rather than monotonically up

Process totals (phys_footprint, all processes):
  - Firefox: ~2419 MB total across 9 processes (main 427, GPU 262, content 439/228/65/25/25,
    extension 948)
  - Chrome: ~1656 MB total across 21 processes (main 234, 7 renderers: 383, 223, 151, 101, 88,
    53, 92; utilities/other smaller)

Chrome (for comparison):
  - 7 renderer processes, largest 383 MB (freshly opened), 223 MB, 151 MB
  - Installed extensions (from Chrome profile): Tampermonkey, WebRTC Control, Cookie manager,
    有道灵动翻译 (Youdao translator) and other small ones — no AdGuard AdBlocker, no uBlock
    Origin, no Immersive Translate
  - So the Chrome vs Firefox comparison is not apples-to-apples: Firefox has 3 heavyweight
    extensions sharing one extension process that Chrome does not have.

Note: the user's profile had extension storage 28 MB for AdGuard and 34 MB for uBlock Origin;
the fresh-profile reproduction starts empty so real-profile memory can be higher.
