import 'dart:ffi';

import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';

/// The mpv runtime is not part of every build machine. Without it the native
/// player cannot start, so the check is skipped instead of failing the run.
bool get _hasLibMpv {
  for (final name in [
    'libmpv.so.2',
    'libmpv.so',
    'libmpv.dylib',
    'mpv-2.dll',
  ]) {
    try {
      DynamicLibrary.open(name);
      return true;
    } on Object {
      continue;
    }
  }
  return false;
}

void main() {
  test('the native player disables unsafe mpv scripts before init', () async {
    MediaKit.ensureInitialized();
    final player = NativePlayer(
      configuration: const PlayerConfiguration(title: 'Mornye test'),
    );
    addTearDown(player.dispose);

    expect(await player.getProperty('load-stats-overlay'), 'no');
    expect(await player.getProperty('load-scripts'), 'no');
    expect(await player.getProperty('load-console'), 'no');
    expect(await player.getProperty('load-commands'), 'no');
    expect(await player.getProperty('load-auto-profiles'), 'no');
    expect(await player.getProperty('load-select'), 'no');
    expect(await player.getProperty('load-context-menu'), 'no');
    expect(await player.getProperty('load-positioning'), 'no');
    expect(await player.getProperty('osc'), 'no');
    expect(await player.getProperty('ytdl'), 'no');
  }, skip: _hasLibMpv ? false : 'libmpv is not installed on this machine');
}
