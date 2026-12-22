import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediaflow/data/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds default platforms on create', () async {
    final platforms = await db.watchPlatforms().first;
    expect(platforms.length, greaterThanOrEqualTo(9));
  });

  test('inserts and queries download task', () async {
    await db.upsertDownload(
      DownloadsCompanion.insert(
        id: 'task-1',
        url: 'https://example.com/sample.mp4',
        title: 'sample.mp4',
        status: const Value('PENDING'),
      ),
    );
    final found = await db.getDownloadByUrl('https://example.com/sample.mp4');
    expect(found, isNotNull);
    expect(found!.title, equals('sample.mp4'));
  });

  test('manages media files and favorites', () async {
    await db.upsertMediaFile(
      MediaFilesCompanion.insert(
        id: 'm1',
        title: 'clip.mp4',
        path: '/tmp/clip.mp4',
        fileSize: const Value(2048),
      ),
    );
    await db.toggleFavorite('f1', 'm1');
    final favs = await db.watchFavoriteMediaIds().first;
    expect(favs.contains('m1'), isTrue);

    await db.toggleFavorite('f2', 'm1');
    final favsAfter = await db.watchFavoriteMediaIds().first;
    expect(favsAfter.contains('m1'), isFalse);
  });

  test('creates playlist and reorders items in transaction', () async {
    await db.upsertPlaylist(
      PlaylistsCompanion.insert(id: 'pl-1', title: 'My Mix'),
    );
    await db.addPlaylistItem(
      PlaylistItemsCompanion.insert(
        id: 'item-1',
        playlistId: 'pl-1',
        position: const Value(0),
        title: const Value('First'),
      ),
    );
    await db.addPlaylistItem(
      PlaylistItemsCompanion.insert(
        id: 'item-2',
        playlistId: 'pl-1',
        position: const Value(1),
        title: const Value('Second'),
      ),
    );

    await db.reorderPlaylistItems(['item-2', 'item-1']);
    final items = await db.watchPlaylistItems('pl-1').first;
    expect(items.first.id, equals('item-2'));
    expect(items.last.id, equals('item-1'));
  });
}
