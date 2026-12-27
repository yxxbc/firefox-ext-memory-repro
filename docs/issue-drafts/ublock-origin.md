# uBlock Origin issue draft

Target: https://github.com/uBlockOrigin/uBlock-issues/issues/new/choose
Title: Firefox 162: fresh profile, idle extension process ~300 MB with uBO only
Submitted: https://github.com/uBlockOrigin/uBlock-issues/issues/4281

---

### Prerequisites

- [x] I verified that this is not a filter list issue.
- [x] This is **NOT** a YouTube of Facebook or Twitch report.
- [x] This is not a support issue or a question.
- [x] I performed a cursory search of the issue tracker to avoid opening a duplicate issue.
- [x] The issue is not present after disabling uBO in the browser.
- [x] I checked the documentation to understand that the issue I am reporting is not normal behavior.

### I tried to reproduce the issue when...

- [x] uBO is the only extension.
- [x] uBO uses default lists and settings.
- [x] using a new, unmodified browser profile.

### Description

Fresh Firefox 162.0.2 profile with only uBlock Origin 1.78.2 installed, idle at
about:blank: the shared WebExtension process (`remoteType=extension`,
`plugin-container`) reaches **271–329 MB** `phys_footprint` within 20 s of launch.
Baseline with no extensions is 56–60 MB.

The value is the whole process's `phys_footprint` — the same metric as Activity
Monitor's "Memory" column on macOS and the Memory column in `about:processes`
(which shows a single aggregate `Extensions (pid)` row because all extensions share
one process — `dom.ipc.processCount.extension=1`).

Across a 20–120 s time series it did not grow monotonically, so this looks like
steady-state baseline memory rather than a leak — but ~300 MB at idle in a clean
profile seems high. Is this expected for uBO 1.78.2 on Firefox 162, and is there a
recommended way to verify what inside the background page accounts for it?

Repro repo with scripts, raw data and per-extension isolation:
https://github.com/yxxbc/firefox-ext-memory-repro
(see `data/per-extension-raw.csv` and `data/timeseries-all-extensions.csv`).

### A specific URL where the issue occurs.

No page involved — occurs at `about:blank` / idle right after startup.

### Steps to Reproduce

1. Create a fresh Firefox 162.0.2 profile.
2. Copy `uBlock0@raymondhill.net.xpi` (v1.78.2) into `profile/extensions/`.
3. Launch Firefox headless (`--headless --no-remote --profile <profile>`); in the repo:
   `scripts/probe.sh ublock 20 <path-to-xpi>`.
4. After 20 s, measure `footprint -p <extension-process-pid>` or check `about:processes`.
   Observed: 271–329 MB (vs. 56–60 MB baseline).

### Expected behavior

Idle background memory close to the no-extension baseline, or a documented expected
range for uBO's background page on Firefox.

### Troubleshooting information

- Firefox 162.0.2, build 20261218144139, macOS 27.3.1 (26C91), arm64
- uBlock Origin 1.78.2, default lists/settings, fresh profile (no stored filter data yet)
- Measurement: `/usr/bin/footprint -p <pid>` → `phys_footprint`
- Repro details/data: https://github.com/yxxbc/firefox-ext-memory-repro
