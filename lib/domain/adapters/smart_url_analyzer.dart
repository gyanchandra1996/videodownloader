import 'package:dio/dio.dart';
import '../../core/utils/url_security.dart';
import '../models/platform_result.dart';
import 'direct_url_adapter.dart';
import 'facebook_adapter.dart';
import 'google_drive_adapter.dart';
import 'instagram_adapter.dart';
import 'platform_adapter.dart';
import 'telegram_adapter.dart';
import 'twitter_adapter.dart';
import 'vimeo_adapter.dart';
import 'youtube_adapter.dart';

class SmartUrlAnalyzer {
  final List<PlatformAdapter> _adapters;
  final DirectUrlAdapter _directUrlAdapter;

  SmartUrlAnalyzer({Dio? dio})
      : _directUrlAdapter = DirectUrlAdapter(dio: dio),
        _adapters = [
          YouTubeAdapter(),
          InstagramAdapter(),
          FacebookAdapter(),
          TwitterAdapter(),
          VimeoAdapter(),
          GoogleDriveAdapter(),
          TelegramAdapter(),
        ];

  /// Identifies the platform synchronously without making network requests.
  String? detectPlatformName(String rawUrl) {
    final extracted = UrlSecurity.extractUrl(rawUrl) ?? rawUrl.trim();
    final validation = UrlSecurity.validate(extracted);
    if (!validation.isValid || validation.uri == null) return null;
    final uri = validation.uri!;
    for (final adapter in _adapters) {
      if (adapter.canHandle(uri)) return adapter.platformName;
    }
    if (_directUrlAdapter.canHandle(uri)) {
      final ext = UrlSecurity.extractExtension(uri);
      if (ext == 'mp3') return 'Direct MP3';
      if (ext == 'mp4') return 'Direct MP4';
      return 'Direct Media';
    }
    if (UrlSecurity.isShortenedUrl(uri)) return 'Shortened Link';
    return null;
  }

  /// Validates and analyzes a URL safely using platform adapters.
  Future<PlatformResult> analyze(String rawUrl) async {
    final candidate = UrlSecurity.extractUrl(rawUrl) ?? rawUrl.trim();
    final validation = UrlSecurity.validate(candidate);

    if (!validation.isValid || validation.uri == null) {
      return PlatformResult(
        platformName: 'Unknown',
        status: PlatformStatus.invalidUrl,
        originalUrl: rawUrl,
        errorMessage: validation.errorMessage ?? 'Invalid URL.',
      );
    }

    final uri = validation.uri!;
    final shortened = UrlSecurity.isShortenedUrl(uri);

    if (shortened) {
      return PlatformResult(
        platformName: 'Shortened Link',
        status: PlatformStatus.previewOnly,
        originalUrl: uri.toString(),
        isShortened: true,
        title: uri.host,
        description:
            'For your security, shortened links are not auto-downloaded. Open in the in-app browser to inspect the destination first.',
        complianceNote: 'Safe redirect inspection enabled.',
      );
    }

    for (final adapter in _adapters) {
      if (adapter.canHandle(uri)) {
        return adapter.getMetadata(uri);
      }
    }

    return _directUrlAdapter.getMetadata(uri);
  }
}
