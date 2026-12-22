import '../models/platform_result.dart';
import 'platform_adapter.dart';

class FacebookAdapter implements PlatformAdapter {
  @override
  String get platformName => 'Facebook';

  @override
  bool canHandle(Uri uri) {
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    return host == 'facebook.com' ||
        host == 'm.facebook.com' ||
        host == 'fb.watch' ||
        host == 'fb.com';
  }

  @override
  bool validateUrl(Uri uri) => canHandle(uri);

  @override
  Future<PlatformStatus> checkDownloadPermission(Uri uri) async =>
      PlatformStatus.previewOnly;

  @override
  Future<List<MediaOption>> getMediaOptions(Uri uri) async => const [];

  @override
  Future<PlatformResult> getMetadata(Uri uri) async {
    return PlatformResult(
      platformName: platformName,
      status: PlatformStatus.previewOnly,
      originalUrl: uri.toString(),
      title: 'Facebook Link',
      description:
          'Facebook media is available for preview only. Open directly in Facebook or the in-app browser.',
      complianceNote:
          'Unauthorized extraction of Facebook video streams is not supported.',
    );
  }
}
