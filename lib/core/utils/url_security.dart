import 'dart:io';

class UrlSecurity {
  UrlSecurity._();

  static const Set<String> _blockedSchemes = {
    'javascript',
    'data',
    'file',
    'content',
    'vbscript',
    'blob',
    'about',
    'intent',
    'market',
    'ftp',
  };

  static const Set<String> _allowedSchemes = {'http', 'https'};

  /// Extracts the first HTTP/HTTPS URL from arbitrary shared text.
  static String? extractUrl(String? text) {
    if (text == null || text.trim().isEmpty) return null;
    final trimmed = text.trim();
    final regex = RegExp(r'https?://[^\s<>"\x27]+', caseSensitive: false);
    final match = regex.firstMatch(trimmed);
    if (match != null) {
      return _cleanTrailingPunctuation(match.group(0)!);
    }
    // Check if the whole string looks like a bare domain URL
    if (!trimmed.contains(' ') &&
        RegExp(r'^[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+(/.*)?$').hasMatch(trimmed)) {
      return 'https://$trimmed';
    }
    return null;
  }

  static String _cleanTrailingPunctuation(String url) {
    var result = url;
    while (result.isNotEmpty &&
        (result.endsWith('.') ||
            result.endsWith(',') ||
            result.endsWith(')') ||
            result.endsWith(']') ||
            result.endsWith(';'))) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }

  /// Validates that a URL is well-formed and uses a safe HTTP/HTTPS scheme.
  static UrlValidationResult validate(String rawUrl) {
    final input = rawUrl.trim();
    if (input.isEmpty) {
      return const UrlValidationResult(
        isValid: false,
        errorMessage: 'Please enter a URL.',
      );
    }

    final uri = Uri.tryParse(input);
    if (uri == null || !uri.hasScheme) {
      return const UrlValidationResult(
        isValid: false,
        errorMessage: 'Invalid URL format. Include https:// at the beginning.',
      );
    }

    final scheme = uri.scheme.toLowerCase();
    if (_blockedSchemes.contains(scheme)) {
      return UrlValidationResult(
        isValid: false,
        errorMessage: 'Blocked unsafe URL scheme: $scheme:',
      );
    }

    if (!_allowedSchemes.contains(scheme)) {
      return UrlValidationResult(
        isValid: false,
        errorMessage: 'Only HTTP and HTTPS URLs are supported.',
      );
    }

    if (uri.host.isEmpty || !uri.host.contains('.')) {
      // Allow localhost for development/testing if explicitly needed
      if (uri.host != 'localhost') {
        return const UrlValidationResult(
          isValid: false,
          errorMessage: 'URL is missing a valid domain name.',
        );
      }
    }

    // Check against userinfo phishing patterns or control chars
    if (input.contains(RegExp(r'[\x00-\x1F\x7F]'))) {
      return const UrlValidationResult(
        isValid: false,
        errorMessage: 'URL contains invalid control characters.',
      );
    }

    return UrlValidationResult(
      isValid: true,
      uri: uri,
      isHttps: scheme == 'https',
    );
  }

  /// Sanitizes a filename so it cannot perform path traversal or contain
  /// illegal Android/Windows filesystem characters.
  static String sanitizeFileName(String rawName, {String fallback = 'media_file'}) {
    var name = rawName.trim();
    // Strip path separators
    name = name.replaceAll(RegExp(r'[/\\]'), '_');
    // Remove illegal characters
    name = name.replaceAll(RegExp(r'[<>:"|?*\x00-\x1F]'), '_');
    // Prevent path traversal
    name = name.replaceAll('..', '_');
    // Collapse whitespace
    name = name.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (name.isEmpty || name == '.' || name == '_') {
      name = fallback;
    }
    if (name.length > 120) {
      final dotIndex = name.lastIndexOf('.');
      if (dotIndex > 0 && name.length - dotIndex <= 8) {
        final ext = name.substring(dotIndex);
        name = name.substring(0, 120 - ext.length) + ext;
      } else {
        name = name.substring(0, 120);
      }
    }
    return name;
  }

  /// Checks whether a candidate file path stays inside the allowed directory.
  static bool isPathInsideDirectory(String filePath, String directoryPath) {
    final normalizedFile = File(filePath).absolute.path;
    final normalizedDir = Directory(directoryPath).absolute.path;
    return normalizedFile.startsWith(normalizedDir);
  }

  static const Set<String> _shortenerHosts = {
    'bit.ly',
    'tinyurl.com',
    't.co',
    'goo.gl',
    'ow.ly',
    'is.gd',
    'buff.ly',
    'rebrand.ly',
    'shorturl.at',
    'rb.gy',
  };

  static bool isShortenedUrl(Uri uri) {
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
    return _shortenerHosts.contains(host);
  }

  static const Set<String> allowedMediaExtensions = {
    'mp4',
    'mkv',
    'webm',
    'mov',
    'avi',
    'm4v',
    '3gp',
    'mp3',
    'm4a',
    'aac',
    'wav',
    'ogg',
    'flac',
    'opus',
  };

  static String? extractExtension(Uri uri) {
    final path = uri.path.toLowerCase();
    final dot = path.lastIndexOf('.');
    if (dot == -1 || dot == path.length - 1) return null;
    final ext = path.substring(dot + 1);
    if (ext.length > 5) return null;
    return ext;
  }
}

class UrlValidationResult {
  final bool isValid;
  final Uri? uri;
  final bool isHttps;
  final String? errorMessage;

  const UrlValidationResult({
    required this.isValid,
    this.uri,
    this.isHttps = false,
    this.errorMessage,
  });
}
