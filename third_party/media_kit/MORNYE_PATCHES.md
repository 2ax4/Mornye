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
- `osc=no`

The embedded audio player does not need mpv's interactive, diagnostic, or
statistics scripts. On affected Linux installations, the built-in `stats.lua`
starts a `lua/stats` thread during initialization and can segfault libmpv while
Mornye is starting. Setting these options after initialization is too late:
the script has already been loaded and started.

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
that all three options are `no` after initialization.

## Upgrading

1. Fetch the new package with `dart pub cache add media_kit --version <version>`.
2. Replace the sources under `third_party/media_kit/lib/` with the new upstream
   package contents, retaining `LICENSE` and this documentation.
3. Re-apply the pre-initialize options in
   `lib/src/player/native/player/real.dart`.
4. Run `flutter test test/media_kit_native_options_test.dart`, then launch the
   Linux app with a saved track and confirm that no `lua/stats` crash occurs.
5. Update `SOURCE.txt`, this file, and the root dependency override if needed.
