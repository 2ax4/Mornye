# Local media_kit patch

Based on `media_kit` 1.2.6 from pub.dev (MIT; the upstream license is retained
in `LICENSE`). The root `pubspec.yaml` overrides `media_kit` with this copy so
normal development builds and CI use the same libmpv initialization behavior.

## Patches

### Disable embedded mpv scripts before initialization

`lib/src/player/native/player/real.dart` now passes these options to libmpv
before `mpv_initialize`:

- `load-stats-overlay=no`
- `load-scripts=no`
- `load-console=no`
- `load-commands=no`
- `load-auto-profiles=no`
- `load-select=no`
- `load-context-menu=no`
- `load-positioning=no`
- `osc=no`
- `ytdl=no`

The embedded audio player does not need mpv's interactive, diagnostic, or
statistics scripts, nor youtube-dl support. On affected Linux installations, the
built-in `ytdl_hook.lua`, `stats.lua`, and `select.lua` scripts start `lua/...`
threads during initialization and can segfault libmpv while Mornye is starting.
Setting these options after initialization is too late: the scripts have already
been loaded and started.

Since mpv 0.42 the built-in scripts are compiled into libmpv and are loaded even
when `load-scripts=no`, so every script switch has to be disabled explicitly.
`ytdl_hook.lua` is the exception: it is only skipped by `ytdl=no`, because all
`load-*` switches leave it running.
## Changed files

Compared with the pub.dev 1.2.6 package:

- `lib/src/player/native/player/real.dart`
- `lib/src/player/native/core/initializer_native_callable.dart` (whitespace only)
- `lib/ffi/README.txt` (whitespace only)
- `pubspec.yaml` (removes screenshot metadata for files not vendored)
- `MORNYE_PATCHES.md` (new)
- `SOURCE.txt` (new)

## Tests

`test/media_kit_native_options_test.dart` creates a native player and verifies
that all ten options are `no` after initialization.

## Upgrading

1. Fetch the new package with `dart pub cache add media_kit --version <version>`.
2. Replace the sources under `third_party/media_kit/lib/` with the new upstream
   package contents, retaining `LICENSE` and this documentation.
3. Re-apply the pre-initialize options in
   `lib/src/player/native/player/real.dart`.
4. Run `flutter test test/media_kit_native_options_test.dart`, then launch the
   Linux app with a saved track and confirm that no `lua/...` crash occurs.
5. Update `SOURCE.txt`, this file, and the root dependency override if needed.
