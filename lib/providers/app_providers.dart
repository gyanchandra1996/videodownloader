import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/notification_service.dart';
import '../core/services/secure_storage_service.dart';
import '../core/services/settings_service.dart';
import '../core/services/share_intent_service.dart';
import '../data/database/app_database.dart';
import '../domain/adapters/smart_url_analyzer.dart';
import '../services/download_engine.dart';
import '../services/media_library_service.dart';
import '../services/youtube_api_service.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final shareIntentServiceProvider = Provider<ShareIntentService>((ref) {
  return ShareIntentService();
});

final urlAnalyzerProvider = Provider<SmartUrlAnalyzer>((ref) {
  return SmartUrlAnalyzer();
});

final downloadEngineProvider = Provider<DownloadEngine>((ref) {
  final engine = DownloadEngine(
    db: ref.watch(databaseProvider),
    notifications: ref.watch(notificationServiceProvider),
    getSettings: () => ref.read(appSettingsProvider),
  );
  ref.onDispose(engine.dispose);
  return engine;
});

final youtubeApiServiceProvider = Provider<YouTubeApiService>((ref) {
  return YouTubeApiService(
    secureStorage: ref.watch(secureStorageProvider),
  );
});

final mediaLibraryServiceProvider = Provider<MediaLibraryService>((ref) {
  return MediaLibraryService(ref.watch(databaseProvider));
});

// Reactive DB streams
final downloadsStreamProvider = StreamProvider<List<Download>>((ref) {
  return ref.watch(databaseProvider).watchDownloads();
});

final mediaFilesStreamProvider = StreamProvider<List<MediaFile>>((ref) {
  return ref.watch(databaseProvider).watchMediaFiles();
});

final favoriteIdsStreamProvider = StreamProvider<Set<String>>((ref) {
  return ref.watch(databaseProvider).watchFavoriteMediaIds();
});

final playlistsStreamProvider = StreamProvider<List<Playlist>>((ref) {
  return ref.watch(databaseProvider).watchPlaylists();
});

final playlistItemsStreamProvider =
    StreamProvider.family<List<PlaylistItem>, String>((ref, playlistId) {
  return ref.watch(databaseProvider).watchPlaylistItems(playlistId);
});

final platformsStreamProvider = StreamProvider<List<Platform>>((ref) {
  return ref.watch(databaseProvider).watchPlatforms();
});

// Computed dashboard metrics
final totalStorageBytesProvider = Provider<int>((ref) {
  final files = ref.watch(mediaFilesStreamProvider).valueOrNull ?? const [];
  return files.fold<int>(0, (sum, item) => sum + item.fileSize);
});

final activeDownloadsCountProvider = Provider<int>((ref) {
  final downloads = ref.watch(downloadsStreamProvider).valueOrNull ?? const [];
  return downloads
      .where((d) =>
          d.status == 'DOWNLOADING' ||
          d.status == 'PENDING' ||
          d.status == 'VALIDATING' ||
          d.status == 'READY')
      .length;
});
