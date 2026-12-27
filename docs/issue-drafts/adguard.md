# AdGuard AdBlocker issue draft

Target: https://github.com/AdguardTeam/AdguardBrowserExtension/issues/new/choose
Title: High memory usage in fresh Firefox profile at idle (AdGuard 5.6.2.9, macOS)

Related open issues: #3697 "High memory usage on Firefox", #2330 "Determine if memory usage can be reduced".
Submitted: https://github.com/AdguardTeam/AdguardBrowserExtension/issues/3706

---

### Please answer the following questions for yourself before submitting an issue

- [x] Filters were updated before reproducing an issue
- [x] I checked the knowledge base and found no answer
- [x] I checked to make sure that this issue has not already been filed

### AdGuard Version

5.6.2.9

### Browser Version

Mozilla Firefox 162.0.2 (build 20261218144139)

### OS Version

macOS 27.3.1 (26C91), arm64, 16 GB RAM

### Ad Blocking

Default lists (fresh profile)

### Privacy

Default lists (fresh profile)

### Social

_No response_

### Annoyances

_No response_

### Security

_No response_

### Other

_No response_

### Language-specific

Default lists (fresh profile)

### What Tracking protection options do you have enabled?

_No response_

### Issue Details

In a fresh, isolated Firefox 162.0.2 profile with **only** AdGuard AdBlocker 5.6.2.9
installed, idle at `about:blank`, the extension uses about **298 MB** in the shared
extension process plus **235 MB** in an additional child process (`5 tab`) — ~533 MB
total `phys_footprint`, measured 20 s after launch with `/usr/bin/footprint`
(same metric as Activity Monitor's "Memory" column and `about:processes` Memory column).

Baseline with no third-party extensions is 56–60 MB. All extensions share one
extension process in Firefox (`dom.ipc.processCount.extension=1`), so `about:processes`
shows a single aggregate `Extensions (pid)` row.

No monotonic growth was observed across 20–120 s, so this looks like baseline
memory rather than a leak; but ~500 MB at idle in a clean profile (before any real
filter-list storage, which is ~28 MB in a used profile) seems high.

Repro repo (scripts, raw data): https://github.com/yxxbc/firefox-ext-memory-repro

### Expected Behavior

Lower idle memory footprint in a fresh Firefox profile, or documented expected range.

### Actual Behavior

298 MB + 235 MB in extension-related processes at idle, 20 s after launch.

### Screenshots

N/A (numbers and repro are in the repo).

### Additional Information

- Isolated profile: fresh `.work` profile in the repo, no other third-party extensions.
- Per-extension scan: `data/per-extension-raw.csv` → AdGuard row 298 MB (`1 tab`), 235 MB (`5 tab`).
- Time series (all 10 extensions): 899 → 1245 → 1671 → 1527 → 1448 MB over 20–120 s.
- Related: #3697 (High memory usage on Firefox), #2330 (Determine if memory usage can be reduced).
