enum PlatformStatus {
  supported,
  previewOnly,
  authRequired,
  unsupported,
  invalidUrl,
  unavailable,
}

extension PlatformStatusX on PlatformStatus {
  String get label {
    switch (this) {
      case PlatformStatus.supported:
        return 'SUPPORTED';
      case PlatformStatus.previewOnly:
        return 'PREVIEW ONLY';
      case PlatformStatus.authRequired:
        return 'AUTH REQUIRED';
      case PlatformStatus.unsupported:
        return 'UNSUPPORTED';
      case PlatformStatus.invalidUrl:
        return 'INVALID URL';
      case PlatformStatus.unavailable:
        return 'UNAVAILABLE';
    }
  }

  String get displayLabel {
    switch (this) {
      case PlatformStatus.supported:
        return 'Download Supported';
      case PlatformStatus.previewOnly:
        return 'Preview Only';
      case PlatformStatus.authRequired:
        return 'Sign-in Required';
      case PlatformStatus.unsupported:
        return 'Not Supported';
      case PlatformStatus.invalidUrl:
        return 'Invalid URL';
      case PlatformStatus.unavailable:
        return 'Unavailable';
    }
  }
}

class MediaOption {
  final String id;
  final String label;
  final String url;
  final String mimeType;
  final int? fileSize;
  final String? quality;
  final bool isAudioOnly;
  final bool isDownloadable;

  const MediaOption({
    required this.id,
    required this.label,
    required this.url,
    this.mimeType = 'video/mp4',
    this.fileSize,
    this.quality,
    this.isAudioOnly = false,
    this.isDownloadable = true,
  });
}

class PlatformResult {
  final String platformName;
  final PlatformStatus status;
  final String? title;
  final String? thumbnail;
  final String? description;
  final Duration? duration;
  final List<MediaOption> mediaOptions;
  final String originalUrl;
  final String? errorMessage;
  final bool isPlaylist;
  final String? playlistId;
  final bool isShortened;
  final String? complianceNote;

  const PlatformResult({
    required this.platformName,
    required this.status,
    required this.originalUrl,
    this.title,
    this.thumbnail,
    this.description,
    this.duration,
    this.mediaOptions = const [],
    this.errorMessage,
    this.isPlaylist = false,
    this.playlistId,
    this.isShortened = false,
    this.complianceNote,
  });

  bool get canDownload =>
      status == PlatformStatus.supported &&
      mediaOptions.any((o) => o.isDownloadable);
}
