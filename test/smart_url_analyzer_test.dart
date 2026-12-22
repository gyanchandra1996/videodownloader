import 'package:flutter_test/flutter_test.dart';
import 'package:mediaflow/core/utils/formatters.dart';
import 'package:mediaflow/domain/adapters/smart_url_analyzer.dart';
import 'package:mediaflow/domain/adapters/youtube_adapter.dart';
import 'package:mediaflow/domain/models/platform_result.dart';

void main() {
  final analyzer = SmartUrlAnalyzer();

  group('SmartUrlAnalyzer', () {
    test('detects YouTube playlist URL as preview only', () async {
      final result = await analyzer.analyze(
        'https://www.youtube.com/playlist?list=PLrAXtmErZgOeiKm4sgNOknGvNjby9efdf',
      );
      expect(result.platformName, equals('YouTube'));
      expect(result.status, equals(PlatformStatus.previewOnly));
      expect(result.isPlaylist, isTrue);
      expect(result.playlistId, equals('PLrAXtmErZgOeiKm4sgNOknGvNjby9efdf'));
      expect(result.canDownload, isFalse);
    });

    test('detects Instagram as auth required', () async {
      final result = await analyzer.analyze('https://www.instagram.com/reel/abc123/');
      expect(result.platformName, equals('Instagram'));
      expect(result.status, equals(PlatformStatus.authRequired));
      expect(result.canDownload, isFalse);
    });

    test('detects shortened URLs safely', () async {
      final result = await analyzer.analyze('https://bit.ly/3xyzabc');
      expect(result.isShortened, isTrue);
      expect(result.status, equals(PlatformStatus.previewOnly));
      expect(result.canDownload, isFalse);
    });

    test('detects invalid URL schemes', () async {
      final result = await analyzer.analyze('javascript:void(0)');
      expect(result.status, equals(PlatformStatus.invalidUrl));
    });

    test('synchronously detects platform names', () {
      expect(analyzer.detectPlatformName('https://youtu.be/dQw4w9WgXcQ'), 'YouTube');
      expect(analyzer.detectPlatformName('https://example.com/song.mp3'), 'Direct MP3');
      expect(analyzer.detectPlatformName('https://example.com/clip.mp4'), 'Direct MP4');
      expect(analyzer.detectPlatformName('https://x.com/user/status/1'), 'X / Twitter');
      expect(analyzer.detectPlatformName('https://drive.google.com/file/d/123'), 'Google Drive');
      expect(analyzer.detectPlatformName('https://vimeo.com/123456'), 'Vimeo');
      expect(analyzer.detectPlatformName('https://t.me/channel/1'), 'Telegram');
    });
  });

  group('YouTubeAdapter', () {
    test('extracts video ID from youtu.be', () {
      expect(
        YouTubeAdapter.extractVideoId(Uri.parse('https://youtu.be/dQw4w9WgXcQ')),
        equals('dQw4w9WgXcQ'),
      );
    });

    test('extracts playlist ID from watch URL', () {
      expect(
        YouTubeAdapter.extractPlaylistId(
          Uri.parse('https://www.youtube.com/watch?v=abc&list=PL999'),
        ),
        equals('PL999'),
      );
    });
  });

  group('Formatters', () {
    test('formats bytes cleanly', () {
      expect(Formatters.formatBytes(0), '0 B');
      expect(Formatters.formatBytes(1024), '1.0 KB');
      expect(Formatters.formatBytes(1024 * 1024 * 5), '5.0 MB');
    });

    test('parses ISO 8601 duration', () {
      expect(Formatters.parseIso8601Duration('PT1H2M30S'), 3750);
      expect(Formatters.parseIso8601Duration('PT4M5S'), 245);
      expect(Formatters.parseIso8601Duration('PT45S'), 45);
    });
  });
}
