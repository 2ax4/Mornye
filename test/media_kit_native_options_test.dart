import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';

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
  });
}
