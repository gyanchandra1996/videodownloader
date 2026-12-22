import 'package:flutter_test/flutter_test.dart';
import 'package:mediaflow/core/utils/url_security.dart';

void main() {
  group('UrlSecurity.validate', () {
    test('accepts valid HTTPS URL', () {
      final res = UrlSecurity.validate('https://example.com/video.mp4');
      expect(res.isValid, isTrue);
      expect(res.isHttps, isTrue);
    });

    test('blocks javascript scheme', () {
      final res = UrlSecurity.validate('javascript:alert(1)');
      expect(res.isValid, isFalse);
      expect(res.errorMessage, contains('Blocked unsafe URL scheme'));
    });

    test('blocks file scheme', () {
      final res = UrlSecurity.validate('file:///etc/passwd');
      expect(res.isValid, isFalse);
    });

    test('rejects empty string', () {
      final res = UrlSecurity.validate('   ');
      expect(res.isValid, isFalse);
    });

    test('rejects missing domain', () {
      final res = UrlSecurity.validate('https://notadomain');
      expect(res.isValid, isFalse);
    });
  });

  group('UrlSecurity.extractUrl', () {
    test('extracts URL from shared YouTube text', () {
      const shared = 'Check out this playlist! https://youtube.com/playlist?list=PL12345.';
      expect(
        UrlSecurity.extractUrl(shared),
        equals('https://youtube.com/playlist?list=PL12345'),
      );
    });
  });

  group('UrlSecurity.sanitizeFileName', () {
    test('strips traversal and illegal chars', () {
      expect(
        UrlSecurity.sanitizeFileName('../../evil:video?.mp4'),
        equals('____evil_video_.mp4'),
      );
    });
  });
}
