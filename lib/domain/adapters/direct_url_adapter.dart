import 'package:dio/dio.dart';
import 'package:mime/mime.dart';
import '../../core/utils/url_security.dart';
import '../models/platform_result.dart';
import 'platform_adapter.dart';

class DirectUrlAdapter implements PlatformAdapter {
  final Dio _dio;

  DirectUrlAdapter({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 8),
                followRedirects: true,
                maxRedirects: 5,
                validateStatus: (status) => status != null && status < 500,
              ),
            );

  @override
  String get platformName => 'Direct Media';

  @override
  bool canHandle(Uri uri) {
    final ext = UrlSecurity.extractExtension(uri);
    return ext != null && UrlSecurity.allowedMediaExtensions.contains(ext);
  }

  @override
  bool validateUrl(Uri uri) =>
      uri.scheme == 'http' || uri.scheme == 'https';

  bool _isAudioExtension(String? ext) {
    return const {'mp3', 'm4a', 'aac', 'wav', 'ogg', 'flac', 'opus'}
        .contains(ext?.toLowerCase());
  }

  String _guessMime(Uri uri, String? headerMime) {
    if (headerMime != null && headerMime.trim().isNotEmpty) {
      return headerMime.split(';').first.trim().toLowerCase();
    }
    return lookupMimeType(uri.path) ?? 'application/octet-stream';
  }

  String _fileNameFromUri(Uri uri) {
    if (uri.pathSegments.isNotEmpty && uri.pathSegments.last.trim().isNotEmpty) {
      return UrlSecurity.sanitizeFileName(Uri.decodeComponent(uri.pathSegments.last));
    }
    return 'media_${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  Future<PlatformStatus> checkDownloadPermission(Uri uri) async {
    return canHandle(uri) ? PlatformStatus.supported : PlatformStatus.unsupported;
  }

  @override
  Future<List<MediaOption>> getMediaOptions(Uri uri) async {
    final ext = UrlSecurity.extractExtension(uri);
    final isAudio = _isAudioExtension(ext);
    final mime = _guessMime(uri, null);
    return [
      MediaOption(
        id: 'direct_primary',
        label: isAudio
            ? 'Direct Audio (${(ext ?? "AUDIO").toUpperCase()})'
            : 'Direct Video (${(ext ?? "VIDEO").toUpperCase()})',
        url: uri.toString(),
        mimeType: mime,
        isAudioOnly: isAudio,
        isDownloadable: true,
      ),
    ];
  }

  @override
  Future<PlatformResult> getMetadata(Uri uri) async {
    final ext = UrlSecurity.extractExtension(uri);
    final fileName = _fileNameFromUri(uri);
    int? contentLength;
    String? headerMime;
    bool supportsDirect = canHandle(uri);

    try {
      final response = await _dio.head<void>(uri.toString());
      final status = response.statusCode ?? 0;
      if (status >= 200 && status < 400) {
        headerMime = response.headers.value('content-type');
        final cl = response.headers.value('content-length');
        if (cl != null) {
          contentLength = int.tryParse(cl);
        }
        final mimeLower = headerMime?.toLowerCase() ?? '';
        if (mimeLower.startsWith('video/') || mimeLower.startsWith('audio/')) {
          supportsDirect = true;
        }
      }
    } catch (_) {
      // Fall back to extension-based detection when HEAD is blocked or offline.
    }

    if (!supportsDirect) {
      return PlatformResult(
        platformName: 'Web Link',
        status: PlatformStatus.unsupported,
        originalUrl: uri.toString(),
        title: fileName,
        description:
            'This URL does not point to a supported direct video or audio file.',
        errorMessage:
            'No authorized direct media stream detected. You can open it in the in-app browser.',
      );
    }

    final resolvedMime = _guessMime(uri, headerMime);
    final isAudio = resolvedMime.startsWith('audio/') || _isAudioExtension(ext);
    final labelPlatform = isAudio
        ? (ext == 'mp3' ? 'Direct MP3' : 'Direct Audio')
        : (ext == 'mp4' ? 'Direct MP4' : 'Direct Video');

    return PlatformResult(
      platformName: labelPlatform,
      status: PlatformStatus.supported,
      originalUrl: uri.toString(),
      title: fileName,
      description: 'Authorized direct ${isAudio ? "audio" : "video"} file ready to download.',
      mediaOptions: [
        MediaOption(
          id: 'direct_primary',
          label: isAudio ? 'Original Audio ($resolvedMime)' : 'Original Video ($resolvedMime)',
          url: uri.toString(),
          mimeType: resolvedMime,
          fileSize: contentLength,
          isAudioOnly: isAudio,
          isDownloadable: true,
        ),
      ],
    );
  }
}
