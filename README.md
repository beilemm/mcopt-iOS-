# mcopt-ios-build

Builds an **iOS arm64** version of the native library from
[mcopt](https://github.com/noahdunnagan/mcopt) (`libmcmetal.dylib`, the Metal renderer for
Minecraft: Java Edition 26.3) on [Codemagic](https://codemagic.io).

Upstream ships the library for macOS only. This repo downloads the official jar at build time,
patches the dylib for iOS, and gives you back a patched jar plus the bare dylib.
No upstream binaries are stored in this repo. The whole build is one file: `codemagic.yaml`.

> **Status: experimental.** Reported to get past the library load on iOS; not verified to render
> correctly. Expect bugs.

## What the patch does

1. Changes the Mach-O platform from macOS to iOS (min iOS 15.0).
2. Rewrites framework paths from the macOS layout (`X.framework/Versions/A/X`) to the flat iOS
   layout (`X.framework/X`).
3. **Stubs four macOS-only functions** the library imports and iOS does not have:
   `CGMainDisplayID`, `CVDisplayLinkCreateWithCGDisplay`, `CVDisplayLinkSetOutputCallback` and
   `CVDisplayLinkStart`. Without this, dyld refuses to load the library
   (`Cannot open library`) or the game dies with `signal 11 pc=0x0` on the first call. The stubs
   are a few arm64 instructions placed in the padding of the `__TEXT` segment:
   `CGMainDisplayID` returns 1, the others just report success.
4. Ad-hoc signs the dylib.
5. Repacks it into the jar and also exports `libmcmetal.dylib` on its own.

The build fails if the platform is not iOS or any `Versions/` path remains.

## Known limitations

- The display-link stub never fires its callback, so mcopt's display-link based frame pacing is
  effectively off.
- Other macOS-only behaviour may still exist; if the game crashes, check the log for
  `signal 11` and report it.
- mcopt replaces Sodium: remove Sodium and mods that require it (Iris, ...) from the mods folder.
- The ad-hoc signature may not be enough on a device. Re-sign with your own certificate or use
  TrollStore / a jailbreak, like any other dylib. Your launcher must also be able to load the
  extracted dylib.

## Usage

1. Fork or clone this repo and add it to Codemagic.
2. Run the `mcopt-ios` workflow.
3. Download from the artifacts:
   - `mcopt-<version>-ios.jar`: drop-in replacement for the mod jar
   - `libmcmetal.dylib`: the bare iOS dylib

| Variable | Purpose |
| --- | --- |
| `MCOPT_VERSION` | Upstream version (default `0.3.0-alpha.2`) |
| `MCOPT_JAR_URL` | Direct URL to an upstream jar; skips the lookup |
| `GITHUB_TOKEN` | Optional, avoids GitHub API rate limits |

You can also commit the upstream jar to the repo root and it will be used instead of downloading.

The stub patcher targets mcopt `0.3.0-alpha.2`. Other versions may work if they use the same
imports and chained-fixups layout; otherwise the build stops with a clear message.

## Credits and license

mcopt is by Noah Dunnagan, licensed under Apache-2.0. This repo contains only build scripts and
does not include or redistribute mcopt itself. Please star the upstream project.
