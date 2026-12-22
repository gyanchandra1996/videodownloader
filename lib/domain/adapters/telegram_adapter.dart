import '../models/platform_result.dart';
import 'platform_adapter.dart';

class TelegramAdapter implements PlatformAdapter {
  @override
  String get platformName => 'Telegram';

  @override
  bool canHandle(Uri uri) {
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    return host == 't.me' || host == 'telegram.me' || host == 'telegram.org';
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
      title: 'Telegram Link',
      description:
          'Open Telegram links directly in the Telegram app or preview in the in-app browser.',
      complianceNote:
          'MediaFlow does not access private Telegram channels or messages.',
    );
  }
}
