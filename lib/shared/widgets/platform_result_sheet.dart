import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/models/platform_result.dart';

class PlatformResultSheet extends StatelessWidget {
  final PlatformResult result;
  final void Function(MediaOption option) onDownload;
  final VoidCallback onOpenBrowser;
  final VoidCallback onOpenExternal;
  final VoidCallback? onOpenPlaylist;

  const PlatformResultSheet({
    super.key,
    required this.result,
    required this.onDownload,
    required this.onOpenBrowser,
    required this.onOpenExternal,
    this.onOpenPlaylist,
  });

  Color _statusColor() {
    switch (result.status) {
      case PlatformStatus.supported:
        return AppColors.success;
      case PlatformStatus.previewOnly:
        return AppColors.electricBlue;
      case PlatformStatus.authRequired:
        return AppColors.warning;
      case PlatformStatus.invalidUrl:
      case PlatformStatus.unsupported:
      case PlatformStatus.unavailable:
        return AppColors.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = _statusColor();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    result.status.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  result.platformName,
                  style: theme.textTheme.labelLarge,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (result.thumbnail != null && result.thumbnail!.startsWith('http'))
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    result.thumbnail!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ),
            if (result.thumbnail != null) const SizedBox(height: 12),
            Text(
              result.title ?? result.platformName,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              result.errorMessage ?? result.description ?? result.originalUrl,
              style: theme.textTheme.bodyMedium,
            ),
            if (result.complianceNote != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        result.complianceNote!,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (result.canDownload) ...[
              const SizedBox(height: 16),
              Text('Available Media', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              ...result.mediaOptions.map(
                (opt) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: Icon(
                        opt.isAudioOnly
                            ? Icons.music_note_rounded
                            : Icons.movie_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(opt.label),
                      subtitle: opt.fileSize != null
                          ? Text(Formatters.formatBytes(opt.fileSize!))
                          : null,
                      trailing: FilledButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          onDownload(opt);
                        },
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text('Download'),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (result.isPlaylist && onOpenPlaylist != null) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onOpenPlaylist!();
                  },
                  icon: const Icon(Icons.playlist_play_rounded),
                  label: const Text('Open in Playlist Manager'),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onOpenBrowser();
                    },
                    icon: const Icon(Icons.language_rounded, size: 18),
                    label: const Text('In-App Browser'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onOpenExternal();
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('Open Original'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
