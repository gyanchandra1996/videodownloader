import '../models/platform_result.dart';
import 'platform_adapter.dart';

class GoogleDriveAdapter implements PlatformAdapter {
  @override
  String get platformName => 'Google Drive';

  @override
  bool canHandle(Uri uri) {
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    return host == 'drive.google.com' || host == 'docs.google.com';
  }

  @override
  bool validateUrl(Uri uri) => canHandle(uri);

  @override
  Future<PlatformStatus> checkDownloadPermission(Uri uri) async =>
      PlatformStatus.authRequired;

  @override
  Future<List<MediaOption>> getMediaOptions(Uri uri) async => const [];

  @override
  Future<PlatformResult> getMetadata(Uri uri) async {
    return PlatformResult(
      platformName: platformName,
      status: PlatformStatus.authRequired,
      originalUrl: uri.toString(),
      title: 'Google Drive File',
      description:
          'Google Drive files require proper sharing permissions or OAuth authorization. Open in Google Drive or browser.',
      complianceNote:
          'MediaFlow does not bypass Google Drive access controls or virus-scan warnings.',
    );
  }
}
