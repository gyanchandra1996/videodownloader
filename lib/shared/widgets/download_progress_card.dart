import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/database/app_database.dart';
import '../../domain/models/download_task_status.dart';

class DownloadProgressCard extends StatelessWidget {
  final Download task;
  final VoidCallback? onPause;
  final VoidCallback? onResume;
  final VoidCallback? onRetry;
  final VoidCallback? onCancel;
  final VoidCallback? onDelete;
  final VoidCallback? onOpen;

  const DownloadProgressCard({
    super.key,
    required this.task,
    this.onPause,
    this.onResume,
    this.onRetry,
    this.onCancel,
    this.onDelete,
    this.onOpen,
  });

  Color _statusColor(DownloadTaskStatus status) {
    switch (status) {
      case DownloadTaskStatus.completed:
        return AppColors.success;
      case DownloadTaskStatus.downloading:
      case DownloadTaskStatus.validating:
        return AppColors.electricBlue;
      case DownloadTaskStatus.paused:
        return AppColors.warning;
      case DownloadTaskStatus.failed:
        return AppColors.error;
      case DownloadTaskStatus.cancelled:
        return AppColors.darkTextMuted;
      case DownloadTaskStatus.pending:
      case DownloadTaskStatus.ready:
        return AppColors.softPurple;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = DownloadTaskStatusX.fromDb(task.status);
    final color = _statusColor(status);
    final percent = (task.progress * 100).clamp(0, 100).round();
    final remainingBytes = task.totalBytes > task.downloadedBytes
        ? task.totalBytes - task.downloadedBytes
        : 0;
    final etaSeconds = task.speedBytesPerSec > 0 && remainingBytes > 0
        ? (remainingBytes / task.speedBytesPerSec).round()
        : 0;

    return Card(
      child: InkWell(
        onTap: status == DownloadTaskStatus.completed ? onOpen : null,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      (task.mimeType ?? '').startsWith('audio/')
                          ? Icons.music_note_rounded
                          : Icons.movie_rounded,
                      color: color,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                status.displayLabel,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: color,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                task.totalBytes > 0
                                    ? '${Formatters.formatBytes(task.downloadedBytes)} / ${Formatters.formatBytes(task.totalBytes)}'
                                    : Formatters.formatBytes(task.downloadedBytes),
                                style: theme.textTheme.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _buildTrailingActions(status),
                ],
              ),
              if (status == DownloadTaskStatus.downloading ||
                  status == DownloadTaskStatus.paused ||
                  status == DownloadTaskStatus.validating) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: task.totalBytes > 0 ? task.progress.clamp(0.0, 1.0) : null,
                    minHeight: 6,
                    backgroundColor: color.withValues(alpha: 0.15),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      task.totalBytes > 0 ? '$percent%' : 'Streaming...',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (status == DownloadTaskStatus.downloading)
                      Text(
                        '${Formatters.formatSpeed(task.speedBytesPerSec.toDouble())}${etaSeconds > 0 ? ' • ETA ${Formatters.formatEta(etaSeconds)}' : ''}',
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ],
              if (task.errorMessage != null && task.errorMessage!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  task.errorMessage!,
                  style: TextStyle(
                    fontSize: 12,
                    color: status == DownloadTaskStatus.failed
                        ? AppColors.error
                        : theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrailingActions(DownloadTaskStatus status) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (status == DownloadTaskStatus.downloading && onPause != null)
          IconButton(
            icon: const Icon(Icons.pause_rounded, size: 20),
            tooltip: 'Pause',
            onPressed: onPause,
          ),
        if (status == DownloadTaskStatus.paused && onResume != null)
          IconButton(
            icon: const Icon(Icons.play_arrow_rounded, size: 20),
            tooltip: 'Resume',
            onPressed: onResume,
          ),
        if ((status == DownloadTaskStatus.failed ||
                status == DownloadTaskStatus.cancelled) &&
            onRetry != null)
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            tooltip: 'Retry',
            onPressed: onRetry,
          ),
        if (status.isActive && onCancel != null)
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 20),
            tooltip: 'Cancel',
            onPressed: onCancel,
          ),
        if (!status.isActive && onDelete != null)
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            tooltip: 'Remove',
            onPressed: onDelete,
          ),
      ],
    );
  }
}
