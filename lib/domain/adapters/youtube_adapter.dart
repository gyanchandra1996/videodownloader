import '../models/platform_result.dart';
import 'platform_adapter.dart';

class YouTubeAdapter implements PlatformAdapter {
  @override
  String get platformName => 'YouTube';

  @override
  bool canHandle(Uri uri) {
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    return host == 'youtube.com' ||
        host == 'm.youtube.com' ||
        host == 'music.youtube.com' ||
        host == 'youtu.be';
  }

  @override
  bool validateUrl(Uri uri) {
    if (!canHandle(uri)) return false;
    return extractPlaylistId(uri) != null || extractVideoId(uri) != null;
  }

  static String? extractPlaylistId(Uri uri) {
    final listParam = uri.queryParameters['list'];
    if (listParam != null && listParam.trim().isNotEmpty) {
      return listParam.trim();
    }
    return null;
  }

  static String? extractVideoId(Uri uri) {
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    if (host == 'youtu.be') {
      final seg = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
      return (seg != null && seg.length >= 6) ? seg : null;
    }
    final v = uri.queryParameters['v'];
    if (v != null && v.trim().isNotEmpty) return v.trim();
    if (uri.pathSegments.length >= 2 &&
        (uri.pathSegments.first == 'shorts' ||
            uri.pathSegments.first == 'embed' ||
            uri.pathSegments.first == 'live')) {
      return uri.pathSegments[1];
    }
    return null;
  }

  @override
  Future<PlatformStatus> checkDownloadPermission(Uri uri) async {
    return PlatformStatus.previewOnly;
  }

  @override
  Future<List<MediaOption>> getMediaOptions(Uri uri) async {
    return const [];
  }

  @override
  Future<PlatformResult> getMetadata(Uri uri) async {
    if (!validateUrl(uri)) {
      return PlatformResult(
        platformName: platformName,
        status: PlatformStatus.invalidUrl,
        originalUrl: uri.toString(),
        errorMessage: 'Not a recognized YouTube video or playlist URL.',
      );
    }

    final playlistId = extractPlaylistId(uri);
    final videoId = extractVideoId(uri);
    final thumbnail = videoId != null
        ? 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg'
        : null;

    if (playlistId != null) {
      return PlatformResult(
        platformName: platformName,
        status: PlatformStatus.previewOnly,
        originalUrl: uri.toString(),
        title: 'YouTube Playlist ($playlistId)',
        thumbnail: thumbnail,
        description:
            'Open in YouTube Playlist Manager to load official metadata, browse items, and save locally.',
        isPlaylist: true,
        playlistId: playlistId,
        complianceNote:
            'YouTube Data API provides official playlist metadata and playback. Unrestricted stream downloading is not permitted.',
      );
    }

    return PlatformResult(
      platformName: platformName,
      status: PlatformStatus.previewOnly,
      originalUrl: uri.toString(),
      title: 'YouTube Video ($videoId)',
      thumbnail: thumbnail,
      description:
          'YouTube videos are available for metadata preview and official playback.',
      complianceNote:
          'Downloading YouTube video streams directly is restricted by YouTube Terms of Service.',
    );
  }
}
