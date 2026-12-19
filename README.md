# mac-executor

Roblox Luau executor for **macOS (Apple Silicon)**, built for Roblox
**0.751.0.7511587 (arm64)**.

It ships as a single image — `libmimalloc.3.dylib` (mimalloc v3.1.6 + the executor
folded into one file) — that takes the place of Roblox's own allocator dylib. No
separate injector, no second dylib, no SIP changes. Once installed it listens on a
loopback socket (first free port in `127.0.0.1:7243-7248`).

## Requirements

- Apple Silicon Mac (arm64)
- macOS with ad-hoc codesigning allowed (the installer signs for you)
- An internet connection the first time (the installer pulls the matching Roblox
  build straight from Roblox's CDN so the offsets line up exactly)

## Install

```bash
git clone https://github.com/alexkkork/mac-executor.git
cd mac-executor
chmod +x install.sh
./install.sh
```

`install.sh` stops any running Roblox, replaces `/Applications/Roblox.app` with the
exact 0.751 build these offsets are locked to, swaps in `libmimalloc.3.dylib`, and
ad-hoc signs everything. Revert any time by reinstalling Roblox normally.

## Use

```bash
open -a Roblox                       # launch, log in, join any game
python3 send.py yourscript.lua       # run a Luau file
echo 'print("hi")' | python3 send.py -   # run from stdin
```

Script output lands in `~/Library/Logs/Roblox/*.log` as `[FLog::CreatorOutput]`
(errors as `[FLog::CreatorError]`).

## This build

Verified in-game on 0.751 this cycle:

- **Stability:** per-script env sandbox — each script gets an isolated globals table (`__index`→shared env), so one script can no longer clobber globals for later scripts (fixes the long-session "globals go nil" drift).
- **Signals:** `getconnections` (real connection objects with `.Function` /
  `.Connected` / `:Disconnect` / `:Disable` / `:Enable`), and **`firesignal` /
  `conn:Fire` / `conn:Defer`** (callbacks scheduled through the engine task
  scheduler — fire on the next tick).
- **Instances:** `getproperties` (marshals Vector3 / Color3 / Enum, etc.),
  property read/write, `cloneref`, `getinstances` / `getnilinstances` /
  `getscripts` / `getmodules`, `GetService`.
- **Environment:** `getgenv` / `getrenv` / `getfenv` / `setfenv`, `getgc`,
  `filtergc`, `setthreadidentity` / `getthreadidentity`, capability bypass,
  `gethui` / `getsenv`.
- **Drawing:** `Drawing.new` (Line / Circle / Text, full datatype properties,
  `:Remove`).
- **Network:** `request`, `HttpGet` (synchronous, returns real content).

Artifact SHA-256 (`libmimalloc.3.dylib`):
`5aca382ec04aaa7bbe88705ed37d299152c0a835825810ff5e640d501548e765`