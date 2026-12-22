import 'package:flutter/material.dart';
import '../../core/utils/formatters.dart';

class StorageInfoCard extends StatelessWidget {
  final int totalBytes;
  final int fileCount;
  final int activeDownloads;
  final VoidCallback? onTap;

  const StorageInfoCard({
    super.key,
    required this.totalBytes,
    required this.fileCount,
    required this.activeDownloads,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _StatTile(
                icon: Icons.folder_copy_rounded,
                color: theme.colorScheme.primary,
                value: '$fileCount',
                label: 'Media Files',
              ),
              _divider(theme),
              _StatTile(
                icon: Icons.sd_storage_rounded,
                color: theme.colorScheme.secondary,
                value: Formatters.formatBytes(totalBytes),
                label: 'Used Storage',
              ),
              _divider(theme),
              _StatTile(
                icon: Icons.downloading_rounded,
                color: const Color(0xFF10B981),
                value: '$activeDownloads',
                label: 'Active Tasks',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider(ThemeData theme) {
    return Container(
      width: 1,
      height: 36,
      color: theme.colorScheme.outline,
      margin: const EdgeInsets.symmetric(horizontal: 8),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _StatTile({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
