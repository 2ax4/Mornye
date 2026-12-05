import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mornye/controllers/player_metadata_controller.dart';
import 'package:mornye/l10n/l10n.dart';
import 'package:mornye/models/settings.dart';
import 'package:mornye/providers/download_history_provider.dart';
import 'package:mornye/providers/music_player_provider.dart';
import 'package:mornye/providers/settings_provider.dart';
import 'package:mornye/screens/track_metadata_screen.dart';
import 'package:mornye/services/library_database.dart';
import 'package:mornye/services/music_player_service.dart';
import 'package:mornye/theme/app_theme.dart';
import 'package:mornye/theme/mornye_theme.dart';
import 'package:mornye/widgets/mornye_context_menu.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/tooltip_finder.dart';

class _Settings extends SettingsNotifier {
  @override
  AppSettings build() => const AppSettings(playerMode: 'internal');
}

class _Handler extends Fake implements MusicPlayerHandler {}

class _Player extends MusicPlayerController {
  final played = <PlayableMedia>[];

  @override
  Future<MusicPlayerHandler?> ensureInitialized() async => _Handler();

  @override
  Future<void> playSingle(PlayableMedia item) async => played.add(item);

  final queued = <PlayableMedia>[];

  @override
  Future<void> addToQueue(PlayableMedia item) async => queued.add(item);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.zarz.mornye/backend');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    messenger.setMockMethodCallHandler(channel, (call) async {
      return switch (call.method) {
        'safStat' => jsonEncode({'exists': true, 'size': 100}),
        'readAudioMetadata' ||
        'readFileMetadata' ||
        'getSafFileModTimes' => '{}',
        'extractCoverToFile' => jsonEncode({'error': 'No cover'}),
        _ => null,
      };
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  for (final local in [false, true]) {
    for (final format in ['flac', 'opus']) {
      for (final menu in [false, true]) {
        testWidgets('metadata Play carries $format file information '
            '(Mornye=true, local=$local, menu=$menu)', (tester) async {
          await tester.binding.setSurfaceSize(const Size(393, 852));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final player = _Player();
          final bitDepth = format == 'flac' ? 24 : null;
          final sampleRate = format == 'flac' ? 96000 : 48000;
          final bitrate = format == 'flac' ? 2800 : 192;
          final path = 'content://library/document/song.$format';
          final screen = local
              ? TrackMetadataScreen(
                  localItem: LocalLibraryItem(
                    id: 'local-song',
                    trackName: 'Song',
                    artistName: 'Artist',
                    albumName: 'Album',
                    filePath: path,
                    scannedAt: DateTime(2026),
                    duration: 210,
                    bitDepth: bitDepth,
                    sampleRate: sampleRate,
                    bitrate: bitrate,
                    format: format,
                    explicit: true,
                  ),
                )
              : TrackMetadataScreen(
                  item: DownloadHistoryItem(
                    id: 'downloaded-song',
                    service: 'example-provider',
                    trackName: 'Song',
                    artistName: 'Artist',
                    albumName: 'Album',
                    filePath: path,
                    downloadedAt: DateTime(2026),
                    duration: 210,
                    bitDepth: bitDepth,
                    sampleRate: sampleRate,
                    bitrate: bitrate,
                    format: format,
                    quality: format == 'flac' ? '24-bit/96kHz' : 'OPUS 192kbps',
                    explicit: true,
                  ),
                );
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                settingsProvider.overrideWith(_Settings.new),
                musicPlayerControllerProvider.overrideWithValue(player),
              ],
              child: MaterialApp(
                theme: MornyeTheme.build(Brightness.dark),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: screen,
              ),
            ),
          );
          await tester.pumpAndSettle();
          if (menu) {
            await tester.tap(findByTooltip('Show menu'));
            await tester.pumpAndSettle();
            await tester.tap(
              find.descendant(
                of: find.byType(MornyeContextMenu),
                matching: find.text('Play'),
              ),
            );
          } else {
            // Play sits with the file actions, below the song details.
            await tester.tap(find.text('Play'));
          }
          await tester.pumpAndSettle();

          final media = player.played.single;
          expect(media.source, path);
          expect(media.title, 'Song');
          expect(media.artist, 'Artist');
          expect(media.album, 'Album');
          expect(media.duration, const Duration(seconds: 210));
          expect(media.bitDepth, bitDepth);
          expect(media.sampleRate, sampleRate);
          expect(media.bitrate, bitrate);
          expect(media.format, format);
          expect(media.explicit, isTrue);

          final reads = <String>[];
          final metadata = PlayerMetadataController(
            readMetadata: (path) async {
              reads.add(path);
              return {};
            },
          );
          addTearDown(metadata.dispose);
          // The player must show the known quality without opening Lyrics
          // or copying the SAF document for a full metadata probe.
          await metadata.load(media.toMediaItem());
          expect(
            metadata.qualityLabel,
            format == 'flac'
                ? 'FLAC  ·  24-bit  ·  96 kHz'
                : 'OPUS  ·  48 kHz  ·  192 kbps',
          );
          expect(reads, isEmpty);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('the Material metadata page reads the file without playing it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final player = _Player();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(_Settings.new),
          musicPlayerControllerProvider.overrideWithValue(player),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TrackMetadataScreen(
            localItem: LocalLibraryItem(
              id: 'local-song',
              trackName: 'Song',
              artistName: 'Artist',
              albumName: 'Album',
              filePath: 'content://library/document/song.flac',
              scannedAt: DateTime(2026),
              format: 'flac',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // The desktop sheet only describes the file; playing it stays with the
    // Mornye page and the player's own controls.
    expect(find.text('Play'), findsNothing);
    expect(find.text('Delete'), findsNothing);
    expect(player.played, isEmpty);
    expect(tester.takeException(), isNull);
  });

  for (final exists in [true, false]) {
    testWidgets('metadata header holds the song actions '
        '(Mornye=true, file exists=$exists)', (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      if (!exists) {
        messenger.setMockMethodCallHandler(channel, (call) async {
          return switch (call.method) {
            'safStat' => jsonEncode({'exists': false}),
            _ => null,
          };
        });
      }
      final player = _Player();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsProvider.overrideWith(_Settings.new),
            musicPlayerControllerProvider.overrideWithValue(player),
          ],
          child: MaterialApp(
            theme: MornyeTheme.build(Brightness.dark),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: TrackMetadataScreen(
              localItem: LocalLibraryItem(
                id: 'local-song',
                trackName: 'Song',
                artistName: 'Artist',
                albumName: 'Album',
                filePath: 'content://library/document/song.flac',
                scannedAt: DateTime(2026),
                format: 'flac',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Play and Delete sit with the file details; the queue and the edit
      // sheet live in the More menu.
      expect(find.text('Play'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();
      expect(player.played, hasLength(exists ? 1 : 0));

      await tester.tap(findByTooltip('Show menu'));
      await tester.pumpAndSettle();
      final round = exists ? findsOneWidget : findsNothing;
      expect(find.text('Edit Metadata'), round);
      expect(find.text('Add to queue'), round);
      if (exists) {
        await tester.tap(find.text('Add to queue'));
        await tester.pumpAndSettle();
        expect(player.queued.single.title, 'Song');
      }
      expect(tester.takeException(), isNull);
    });
  }
}
