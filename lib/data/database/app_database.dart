import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class Downloads extends Table {
  TextColumn get id => text()();
  TextColumn get url => text()();
  TextColumn get title => text()();
  TextColumn get status => text().withDefault(const Constant('PENDING'))();
  RealColumn get progress => real().withDefault(const Constant(0.0))();
  IntColumn get totalBytes => integer().withDefault(const Constant(0))();
  IntColumn get downloadedBytes => integer().withDefault(const Constant(0))();
  TextColumn get filePath => text().nullable()();
  TextColumn get mimeType => text().nullable()();
  TextColumn get platformName => text().withDefault(const Constant('Direct'))();
  TextColumn get errorMessage => text().nullable()();
  BoolColumn get supportsResume => boolean().withDefault(const Constant(false))();
  IntColumn get speedBytesPerSec => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class MediaFiles extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get path => text().unique()();
  TextColumn get mimeType => text().withDefault(const Constant('video/mp4'))();
  IntColumn get fileSize => integer().withDefault(const Constant(0))();
  IntColumn get duration => integer().withDefault(const Constant(0))(); // seconds
  TextColumn get thumbnailPath => text().nullable()();
  IntColumn get lastPositionMs => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class Playlists extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get thumbnail => text().nullable()();
  TextColumn get sourceType => text().withDefault(const Constant('local'))(); // 'local' | 'youtube'
  TextColumn get sourceId => text().nullable()();
  TextColumn get channelTitle => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get lastOpenedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class PlaylistItems extends Table {
  TextColumn get id => text()();
  TextColumn get playlistId =>
      text().references(Playlists, #id, onDelete: KeyAction.cascade)();
  TextColumn get mediaId =>
      text().nullable().references(MediaFiles, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer().withDefault(const Constant(0))();
  TextColumn get externalVideoId => text().nullable()();
  TextColumn get title => text().nullable()();
  TextColumn get thumbnail => text().nullable()();
  TextColumn get channelTitle => text().nullable()();
  IntColumn get durationSeconds => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class Platforms extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  TextColumn get integrationStatus => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class DownloadHistory extends Table {
  TextColumn get id => text()();
  TextColumn get taskId =>
      text().references(Downloads, #id, onDelete: KeyAction.cascade)();
  TextColumn get status => text()();
  DateTimeColumn get completedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class Favorites extends Table {
  TextColumn get id => text()();
  TextColumn get mediaId =>
      text().unique().references(MediaFiles, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class AppSettings extends Table {
  @override
  String get tableName => 'settings';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Downloads,
    MediaFiles,
    Playlists,
    PlaylistItems,
    Platforms,
    DownloadHistory,
    Favorites,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _createIndexes();
          await _seedDefaultPlatforms();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          // Future migrations go here cleanly.
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<void> _createIndexes() async {
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_downloads_status ON downloads(status)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_downloads_created ON downloads(created_at DESC)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_media_created ON media_files(created_at DESC)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_media_mime ON media_files(mime_type)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_playlist_items_pid_pos ON playlist_items(playlist_id, position)');
    await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_history_task ON download_history(task_id)');
  }

  Future<void> _seedDefaultPlatforms() async {
    final defaults = [
      PlatformsCompanion.insert(
        id: 'youtube',
        name: 'YouTube',
        integrationStatus: 'PREVIEW_ONLY',
      ),
      PlatformsCompanion.insert(
        id: 'instagram',
        name: 'Instagram',
        integrationStatus: 'AUTH_REQUIRED',
      ),
      PlatformsCompanion.insert(
        id: 'facebook',
        name: 'Facebook',
        integrationStatus: 'PREVIEW_ONLY',
      ),
      PlatformsCompanion.insert(
        id: 'twitter',
        name: 'X / Twitter',
        integrationStatus: 'PREVIEW_ONLY',
      ),
      PlatformsCompanion.insert(
        id: 'vimeo',
        name: 'Vimeo',
        integrationStatus: 'PREVIEW_ONLY',
      ),
      PlatformsCompanion.insert(
        id: 'gdrive',
        name: 'Google Drive',
        integrationStatus: 'AUTH_REQUIRED',
      ),
      PlatformsCompanion.insert(
        id: 'telegram',
        name: 'Telegram',
        integrationStatus: 'PREVIEW_ONLY',
      ),
      PlatformsCompanion.insert(
        id: 'direct_mp4',
        name: 'Direct MP4',
        integrationStatus: 'SUPPORTED',
      ),
      PlatformsCompanion.insert(
        id: 'direct_mp3',
        name: 'Direct MP3',
        integrationStatus: 'SUPPORTED',
      ),
    ];

    await batch((b) {
      b.insertAllOnConflictUpdate(platforms, defaults);
    });
  }

  // ---- Downloads Queries ----
  Stream<List<Download>> watchDownloads() {
    return (select(downloads)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<List<Download>> getAllDownloads() {
    return (select(downloads)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Future<Download?> getDownloadByUrl(String url) {
    return (select(downloads)..where((t) => t.url.equals(url)))
        .getSingleOrNull();
  }

  Future<void> upsertDownload(DownloadsCompanion entry) {
    return into(downloads).insertOnConflictUpdate(entry);
  }

  Future<void> updateDownloadProgress({
    required String id,
    required String status,
    required double progress,
    required int downloadedBytes,
    required int totalBytes,
    required int speedBytesPerSec,
    String? errorMessage,
    bool? supportsResume,
  }) {
    return (update(downloads)..where((t) => t.id.equals(id))).write(
      DownloadsCompanion(
        status: Value(status),
        progress: Value(progress),
        downloadedBytes: Value(downloadedBytes),
        totalBytes: Value(totalBytes),
        speedBytesPerSec: Value(speedBytesPerSec),
        errorMessage: Value(errorMessage),
        supportsResume:
            supportsResume != null ? Value(supportsResume) : const Value.absent(),
      ),
    );
  }

  Future<void> recordDownloadHistory({
    required String id,
    required String taskId,
    required String status,
  }) {
    return into(downloadHistory).insert(
      DownloadHistoryCompanion.insert(
        id: id,
        taskId: taskId,
        status: status,
      ),
    );
  }

  Future<void> deleteDownload(String id) {
    return (delete(downloads)..where((t) => t.id.equals(id))).go();
  }

  Future<void> clearDownloadHistory() async {
    await transaction(() async {
      await delete(downloadHistory).go();
      await (delete(downloads)
            ..where((t) => t.status.isIn(['COMPLETED', 'FAILED', 'CANCELLED'])))
          .go();
    });
  }

  // ---- Media Files Queries ----
  Stream<List<MediaFile>> watchMediaFiles() {
    return (select(mediaFiles)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<List<MediaFile>> getAllMediaFiles() {
    return (select(mediaFiles)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Future<void> upsertMediaFile(MediaFilesCompanion entry) {
    return into(mediaFiles).insertOnConflictUpdate(entry);
  }

  Future<void> updateMediaTitle(String id, String newTitle) {
    return (update(mediaFiles)..where((t) => t.id.equals(id))).write(
      MediaFilesCompanion(title: Value(newTitle)),
    );
  }

  Future<void> updateMediaPosition(String id, int positionMs) {
    return (update(mediaFiles)..where((t) => t.id.equals(id))).write(
      MediaFilesCompanion(lastPositionMs: Value(positionMs)),
    );
  }

  Future<void> deleteMediaFile(String id) {
    return (delete(mediaFiles)..where((t) => t.id.equals(id))).go();
  }

  // ---- Favorites Queries ----
  Stream<Set<String>> watchFavoriteMediaIds() {
    return select(favorites).watch().map(
          (rows) => rows.map((r) => r.mediaId).toSet(),
        );
  }

  Future<void> toggleFavorite(String favId, String mediaId) async {
    final existing = await (select(favorites)
          ..where((t) => t.mediaId.equals(mediaId)))
        .getSingleOrNull();
    if (existing != null) {
      await (delete(favorites)..where((t) => t.mediaId.equals(mediaId))).go();
    } else {
      await into(favorites).insert(
        FavoritesCompanion.insert(id: favId, mediaId: mediaId),
      );
    }
  }

  // ---- Playlists Queries ----
  Stream<List<Playlist>> watchPlaylists() {
    return (select(playlists)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<Playlist?> getPlaylistById(String id) {
    return (select(playlists)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<Playlist?> getPlaylistBySourceId(String sourceId) {
    return (select(playlists)..where((t) => t.sourceId.equals(sourceId)))
        .getSingleOrNull();
  }

  Future<void> upsertPlaylist(PlaylistsCompanion entry) {
    return into(playlists).insertOnConflictUpdate(entry);
  }

  Future<void> renamePlaylist(String id, String title) {
    return (update(playlists)..where((t) => t.id.equals(id))).write(
      PlaylistsCompanion(title: Value(title)),
    );
  }

  Future<void> markPlaylistOpened(String id) {
    return (update(playlists)..where((t) => t.id.equals(id))).write(
      PlaylistsCompanion(lastOpenedAt: Value(DateTime.now())),
    );
  }

  Future<void> deletePlaylist(String id) {
    return (delete(playlists)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<PlaylistItem>> watchPlaylistItems(String playlistId) {
    return (select(playlistItems)
          ..where((t) => t.playlistId.equals(playlistId))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .watch();
  }

  Future<void> replacePlaylistItems(
      String playlistId, List<PlaylistItemsCompanion> items) async {
    await transaction(() async {
      await (delete(playlistItems)
            ..where((t) => t.playlistId.equals(playlistId)))
          .go();
      if (items.isNotEmpty) {
        await batch((b) {
          b.insertAll(playlistItems, items);
        });
      }
    });
  }

  Future<void> addPlaylistItem(PlaylistItemsCompanion item) {
    return into(playlistItems).insertOnConflictUpdate(item);
  }

  Future<void> deletePlaylistItem(String id) {
    return (delete(playlistItems)..where((t) => t.id.equals(id))).go();
  }

  Future<void> reorderPlaylistItems(List<String> orderedIds) async {
    await transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        await (update(playlistItems)..where((t) => t.id.equals(orderedIds[i])))
            .write(PlaylistItemsCompanion(position: Value(i)));
      }
    });
  }

  // ---- Platforms Queries ----
  Stream<List<Platform>> watchPlatforms() => select(platforms).watch();

  // ---- Settings Queries ----
  Future<String?> getSetting(String key) async {
    final row = await (select(appSettings)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) {
    return into(appSettings).insertOnConflictUpdate(
      AppSettingsCompanion.insert(key: key, value: value),
    );
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'mediaflow.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
