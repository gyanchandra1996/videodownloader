import 'dart:io';

import 'package:drift/drift.dart';
import 'package:file_picker/file_picker.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../data/database/app_database.dart';

class MediaLibraryService {
  final AppDatabase _db;
  final _uuid = const Uuid();

  MediaLibraryService(this._db);

  Future<int> importLocalMedia() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.media,
      allowMultiple: true,
    );
    if (result == null || result.files.isEmpty) return 0;

    int imported = 0;
    for (final picked in result.files) {
      final path = picked.path;
      if (path == null || path.isEmpty) continue;
      final file = File(path);
      if (!await file.exists()) continue;
      final size = await file.length();
      final mime = lookupMimeType(path) ?? 'video/mp4';

      await _db.upsertMediaFile(
        MediaFilesCompanion.insert(
          id: _uuid.v4(),
          title: p.basename(path),
          path: path,
          mimeType: Value(mime),
          fileSize: Value(size),
        ),
      );
      imported++;
    }
    return imported;
  }

  Future<void> renameMedia(MediaFile media, String newTitle) async {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return;
    await _db.updateMediaTitle(media.id, trimmed);
  }

  Future<void> deleteMedia(MediaFile media, {bool deleteFromDisk = false}) async {
    if (deleteFromDisk) {
      final file = File(media.path);
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }
    }
    await _db.deleteMediaFile(media.id);
  }

  Future<void> toggleFavorite(String mediaId) async {
    await _db.toggleFavorite(_uuid.v4(), mediaId);
  }

  Future<void> shareMedia(MediaFile media) async {
    final file = File(media.path);
    if (await file.exists()) {
      await Share.shareXFiles([XFile(media.path)], text: media.title);
    }
  }

  Future<bool> openExternalUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
