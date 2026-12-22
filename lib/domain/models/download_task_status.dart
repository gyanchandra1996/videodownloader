enum DownloadTaskStatus {
  pending,
  validating,
  ready,
  downloading,
  paused,
  completed,
  failed,
  cancelled,
}

extension DownloadTaskStatusX on DownloadTaskStatus {
  String get dbValue => name.toUpperCase();

  static DownloadTaskStatus fromDb(String value) {
    final normalized = value.trim().toLowerCase();
    return DownloadTaskStatus.values.firstWhere(
      (e) => e.name == normalized,
      orElse: () => DownloadTaskStatus.pending,
    );
  }

  String get displayLabel {
    switch (this) {
      case DownloadTaskStatus.pending:
        return 'Pending';
      case DownloadTaskStatus.validating:
        return 'Validating';
      case DownloadTaskStatus.ready:
        return 'Ready';
      case DownloadTaskStatus.downloading:
        return 'Downloading';
      case DownloadTaskStatus.paused:
        return 'Paused';
      case DownloadTaskStatus.completed:
        return 'Completed';
      case DownloadTaskStatus.failed:
        return 'Failed';
      case DownloadTaskStatus.cancelled:
        return 'Cancelled';
    }
  }

  bool get isActive =>
      this == DownloadTaskStatus.pending ||
      this == DownloadTaskStatus.validating ||
      this == DownloadTaskStatus.ready ||
      this == DownloadTaskStatus.downloading;
}
