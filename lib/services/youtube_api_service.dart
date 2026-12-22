import 'package:dio/dio.dart';
import '../core/services/secure_storage_service.dart';
import '../core/utils/formatters.dart';

class YouTubeVideoItem {
  final String videoId;
  final String title;
  final String? thumbnail;
  final String? channelTitle;
  final int durationSeconds;
  final int position;

  const YouTubeVideoItem({
    required this.videoId,
    required this.title,
    required this.position,
    this.thumbnail,
    this.channelTitle,
    this.durationSeconds = 0,
  });
}

class YouTubePlaylistResult {
  final String playlistId;
  final String title;
  final String? description;
  final String? thumbnail;
  final String? channelTitle;
  final List<YouTubeVideoItem> items;
  final String? nextPageToken;

  const YouTubePlaylistResult({
    required this.playlistId,
    required this.title,
    required this.items,
    this.description,
    this.thumbnail,
    this.channelTitle,
    this.nextPageToken,
  });
}

class YouTubeApiException implements Exception {
  final String message;
  final bool missingApiKey;

  const YouTubeApiException(this.message, {this.missingApiKey = false});

  @override
  String toString() => message;
}

/// Official YouTube Data API v3 metadata client.
/// Never extracts or downloads restricted video streams.
class YouTubeApiService {
  final SecureStorageService _secureStorage;
  final Dio _dio;

  YouTubeApiService({
    required SecureStorageService secureStorage,
    Dio? dio,
  })  : _secureStorage = secureStorage,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://www.googleapis.com/youtube/v3',
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 15),
              ),
            );

  Future<String> _requireKey() async {
    final key = await _secureStorage.getYouTubeApiKey();
    if (key == null || key.isEmpty) {
      throw const YouTubeApiException(
        'No YouTube Data API key configured. Add your official API key in Settings to load full playlist metadata.',
        missingApiKey: true,
      );
    }
    return key;
  }

  Future<YouTubePlaylistResult> fetchPlaylist(
    String playlistId, {
    String? pageToken,
    int maxResults = 25,
  }) async {
    final apiKey = await _requireKey();

    try {
      String title = 'YouTube Playlist';
      String? description;
      String? thumbnail;
      String? channelTitle;

      // Only fetch playlist metadata on the first page
      if (pageToken == null) {
        final plResp = await _dio.get<Map<String, dynamic>>(
          '/playlists',
          queryParameters: {
            'part': 'snippet',
            'id': playlistId,
            'key': apiKey,
          },
        );
        final plItems = (plResp.data?['items'] as List?) ?? const [];
        if (plItems.isEmpty) {
          throw const YouTubeApiException(
            'Playlist not found or is private/unavailable.',
          );
        }
        final snippet = plItems.first['snippet'] as Map<String, dynamic>? ?? {};
        title = snippet['title']?.toString() ?? title;
        description = snippet['description']?.toString();
        channelTitle = snippet['channelTitle']?.toString();
        final thumbs = snippet['thumbnails'] as Map<String, dynamic>?;
        thumbnail = thumbs?['high']?['url']?.toString() ??
            thumbs?['medium']?['url']?.toString() ??
            thumbs?['default']?['url']?.toString();
      }

      final itemsResp = await _dio.get<Map<String, dynamic>>(
        '/playlistItems',
        queryParameters: {
          'part': 'snippet,contentDetails',
          'playlistId': playlistId,
          'maxResults': maxResults,
          if (pageToken != null) 'pageToken': pageToken,
          'key': apiKey,
        },
      );

      final rawItems = (itemsResp.data?['items'] as List?) ?? const [];
      final nextToken = itemsResp.data?['nextPageToken']?.toString();

      final videoIds = <String>[];
      final tempItems = <Map<String, dynamic>>[];

      for (final raw in rawItems) {
        final map = raw as Map<String, dynamic>;
        final snippet = map['snippet'] as Map<String, dynamic>? ?? {};
        final contentDetails =
            map['contentDetails'] as Map<String, dynamic>? ?? {};
        final vid = contentDetails['videoId']?.toString() ??
            snippet['resourceId']?['videoId']?.toString();
        if (vid != null && vid.isNotEmpty) {
          videoIds.add(vid);
          tempItems.add({
            'videoId': vid,
            'title': snippet['title']?.toString() ?? 'Untitled Video',
            'channelTitle': snippet['videoOwnerChannelTitle']?.toString() ??
                snippet['channelTitle']?.toString(),
            'position': (snippet['position'] as int?) ?? tempItems.length,
            'thumbnail': snippet['thumbnails']?['medium']?['url']?.toString() ??
                snippet['thumbnails']?['default']?['url']?.toString() ??
                'https://i.ytimg.com/vi/$vid/mqdefault.jpg',
          });
        }
      }

      // Fetch durations in a single batch call
      final durations = <String, int>{};
      if (videoIds.isNotEmpty) {
        final vidResp = await _dio.get<Map<String, dynamic>>(
          '/videos',
          queryParameters: {
            'part': 'contentDetails',
            'id': videoIds.join(','),
            'key': apiKey,
          },
        );
        final vidList = (vidResp.data?['items'] as List?) ?? const [];
        for (final v in vidList) {
          final vm = v as Map<String, dynamic>;
          final id = vm['id']?.toString();
          final iso = vm['contentDetails']?['duration']?.toString();
          if (id != null && iso != null) {
            durations[id] = Formatters.parseIso8601Duration(iso);
          }
        }
      }

      final resultItems = tempItems
          .map(
            (m) => YouTubeVideoItem(
              videoId: m['videoId'] as String,
              title: m['title'] as String,
              channelTitle: m['channelTitle'] as String?,
              thumbnail: m['thumbnail'] as String?,
              position: m['position'] as int,
              durationSeconds: durations[m['videoId'] as String] ?? 0,
            ),
          )
          .toList();

      return YouTubePlaylistResult(
        playlistId: playlistId,
        title: title,
        description: description,
        thumbnail: thumbnail,
        channelTitle: channelTitle,
        items: resultItems,
        nextPageToken: nextToken,
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 400 || status == 403) {
        final apiMsg = e.response?.data is Map
            ? (e.response?.data['error']?['message']?.toString())
            : null;
        throw YouTubeApiException(
          apiMsg ?? 'YouTube API request rejected (HTTP $status). Check your API key and quota.',
        );
      }
      if (status == 404) {
        throw const YouTubeApiException('YouTube playlist not found.');
      }
      throw YouTubeApiException(
        e.message ?? 'Failed to reach YouTube Data API.',
      );
    }
  }
}
