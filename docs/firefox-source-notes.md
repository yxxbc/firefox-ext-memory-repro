# Firefox source notes

Source: `mozilla-firefox/firefox` (branch `main`, commit `75dd3802`, sparse checkout of
`modules/libpref/init`, `browser/app/profile`, `toolkit/components/extensions`,
`toolkit/components/aboutprocesses`, `toolkit/components/processtools`, `dom/ipc`,
`browser/components/extensions`, `xpcom/base`).

## 1. Desktop Firefox runs extensions out-of-process

`browser/app/profile/firefox.js:70`

```js
pref("extensions.webextensions.remote", true);
```

The libpref default in `modules/libpref/init/StaticPrefList.yaml:7006` is `false`
(cross-product default), but Firefox desktop overrides it to `true`.

## 2. All WebExtensions share ONE extension process

`modules/libpref/init/all.js:1848-1849`

```js
// WebExtensions only support a single extension process.
pref("dom.ipc.processCount.extension", 1);
```

`toolkit/components/extensions/Extension.sys.mjs:12-27` (file header comment):

```js
 * TODO(rpl): we are current restricting the extensions to a single process
 * (set as the current default value of the "dom.ipc.processCount.extension"
 * preference), if we switch to use more than one extension process, we have to
 * be sure that all the browser's frameLoader are associated to the same process, ...
```

and `toolkit/components/extensions/Extension.sys.mjs:3515-3519`:

```js
    if (this.remote && lazy.processCount !== 1) {
      throw new Error(
        "Out-of-process WebExtensions are not supported with multiple child processes"
      );
    }
```

So more than one out-of-process extension process is explicitly unsupported right now.

## 3. about:processes shows one aggregate "Extensions" row

`toolkit/components/aboutprocesses/content/aboutProcesses.js:741-743`

```js
      case "extension":
        fluentName = "about-processes-extension-process";
        classNames = ["extensions"];
        break;
```

Localization `toolkit/locales/en-US/toolkit/about/aboutProcesses.ftl:89`:

```
about-processes-extension-process = Extensions ({ $pid })
```

## 4. The Memory column is the whole process's phys_footprint

`toolkit/components/processtools/ProcInfo.mm:115-121` (macOS implementation):

```cpp
    // The phys_footprint value (introduced in 10.11) of the TASK_VM_INFO data
    // matches the value in the 'Memory' column of the Activity Monitor.
    task_vm_info_data_t task_vm_info;
    ...
    info.memory = kr == KERN_SUCCESS ? task_vm_info.phys_footprint : 0;
```

and `GetCurrentProcessMemoryUsage` (`ProcInfo.mm:27-43`) also returns
`info.phys_footprint`. So the 836 MB shown in the user's screenshot is the
`phys_footprint` of the single shared extension process, not an attribution to one
extension.

## 5. No per-extension memory reporting in about:memory

`toolkit/components/extensions/ExtensionPolicyService.cpp:250-274`: the extension
policy service implements `nsIMemoryReporter::CollectReports`, but for each active
extension it only reports a *count*:

```cpp
    NS_ConvertUTF16ToUTF8 name(ext->Name()); ...
    aHandleReport->Callback(""_ns, path, KIND_NONHEAP, UNITS_COUNT, 1,
                            "WebExtensions that are active in this session"_ns,
                            aData);
```

No byte-size report per extension exists in this file / the checked-out extension
component. That means Firefox has no built-in way to attribute extension-process
memory to individual extensions.

## Conclusion from source

- The single shared extension process is intentional/known (TODO + hard error for
  `processCount != 1`), not a leak.
- `about:processes` memory is per-process `phys_footprint`; with several extensions the
  value is the sum of all of their background data, so it cannot tell which extension
  is responsible.
- No Firefox source path was found that would suggest a memory leak here; the high
  number is the extension set's own memory. The Firefox-side issue is architectural
  (single process, no per-extension attribution), which is an enhancement/bug-report
  topic rather than a demonstrated leak.
