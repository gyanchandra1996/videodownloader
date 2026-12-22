import '../models/platform_result.dart';

abstract class PlatformAdapter {
  String get platformName;

  bool canHandle(Uri uri);

  bool validateUrl(Uri uri);

  Future<PlatformResult> getMetadata(Uri uri);

  Future<List<MediaOption>> getMediaOptions(Uri uri);

  Future<PlatformStatus> checkDownloadPermission(Uri uri);
}
