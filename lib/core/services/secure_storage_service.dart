import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _youtubeApiKey = 'youtube_data_api_key';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<String?> getYouTubeApiKey() async {
    try {
      final key = await _storage.read(key: _youtubeApiKey);
      return (key != null && key.trim().isNotEmpty) ? key.trim() : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveYouTubeApiKey(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) {
      await _storage.delete(key: _youtubeApiKey);
    } else {
      await _storage.write(key: _youtubeApiKey, value: trimmed);
    }
  }

  Future<void> clearYouTubeApiKey() async {
    await _storage.delete(key: _youtubeApiKey);
  }
}
