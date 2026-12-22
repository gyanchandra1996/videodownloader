import '../models/platform_result.dart';
import 'platform_adapter.dart';

class VimeoAdapter implements PlatformAdapter {
  @override
  String get platformName => 'Vimeo';

  @override
  bool canHandle(Uri uri) {
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    return host == 'vimeo.com' || host == 'player.vimeo.com';
  }

  @override
  bool validateUrl(Uri uri) => canHandle(uri) && uri.pathSegments.isNotEmpty;

  @override
  Future<PlatformStatus> checkDownloadPermission(Uri uri) async =>
      PlatformStatus.previewOnly;

  @override
  Future<List<MediaOption>> getMediaOptions(Uri uri) async => const [];

  @override
  Future<PlatformResult> getMetadata(Uri uri) async {
    if (!validateUrl(uri)) {
      return PlatformResult(
        platformName: platformName,
        status: PlatformStatus.invalidUrl,
        originalUrl: uri.toString(),
        errorMessage: 'Invalid Vimeo URL.',
      );
    }
    return PlatformResult(
      platformName: platformName,
      status: PlatformStatus.previewOnly,
      originalUrl: uri.toString(),
      title: 'Vimeo Video',
      description:
          'Vimeo videos are shown in preview mode unless the owner provides an authorized direct download link.',
      complianceNote:
          'Only creator-authorized direct files can be downloaded.',
    );
  }
}
