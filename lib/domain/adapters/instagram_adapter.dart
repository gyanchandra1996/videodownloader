import '../models/platform_result.dart';
import 'platform_adapter.dart';

class InstagramAdapter implements PlatformAdapter {
  @override
  String get platformName => 'Instagram';

  @override
  bool canHandle(Uri uri) {
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    return host == 'instagram.com' || host == 'instagr.am';
  }

  @override
  bool validateUrl(Uri uri) => canHandle(uri) && uri.pathSegments.isNotEmpty;

  @override
  Future<PlatformStatus> checkDownloadPermission(Uri uri) async =>
      PlatformStatus.authRequired;

  @override
  Future<List<MediaOption>> getMediaOptions(Uri uri) async => const [];

  @override
  Future<PlatformResult> getMetadata(Uri uri) async {
    if (!validateUrl(uri)) {
      return PlatformResult(
        platformName: platformName,
        status: PlatformStatus.invalidUrl,
        originalUrl: uri.toString(),
        errorMessage: 'Invalid Instagram URL.',
      );
    }
    return PlatformResult(
      platformName: platformName,
      status: PlatformStatus.authRequired,
      originalUrl: uri.toString(),
      title: 'Instagram Media',
      description:
          'Instagram requires official authorization. Open in Instagram or the in-app browser to view.',
      complianceNote:
          'MediaFlow does not scrape restricted Instagram content or bypass authentication.',
    );
  }
}
