import '../models/platform_result.dart';
import 'platform_adapter.dart';

class TwitterAdapter implements PlatformAdapter {
  @override
  String get platformName => 'X / Twitter';

  @override
  bool canHandle(Uri uri) {
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    return host == 'twitter.com' ||
        host == 'mobile.twitter.com' ||
        host == 'x.com' ||
        host == 'mobile.x.com';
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
      title: 'X / Twitter Post',
      description:
          'X / Twitter links open in preview mode. Use official platform playback or in-app browser.',
      complianceNote:
          'MediaFlow respects platform API terms and does not scrape X media.',
    );
  }
}
