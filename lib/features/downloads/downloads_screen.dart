import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/database/app_database.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/download_progress_card.dart';
import '../../shared/widgets/empty_state_widget.dart';

class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key});

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final asyncDownloads = ref.watch(downloadsStreamProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: 'Downloads',
                subtitle: 'Queue, progress & history',
                trailing: IconButton.filledTonal(
                  tooltip: 'Add direct URL',
                  icon: const Icon(Icons.add_link_rounded),
                  onPressed: _showQuickAddDialog,
                ),
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'All',
                      selected: _filter == 'all',
                      onTap: () => setState(() => _filter = 'all'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Active',
                      selected: _filter == 'active',
                      onTap: () => setState(() => _filter = 'active'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Completed',
                      selected: _filter == 'completed',
                      onTap: () => setState(() => _filter = 'completed'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Failed',
                      selected: _filter == 'failed',
                      onTap: () => setState(() => _filter = 'failed'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: asyncDownloads.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (all) {
                    final filtered = _applyFilter(all);
                    if (filtered.isEmpty) {
                      return EmptyStateWidget(
                        icon: Icons.downloading_rounded,
                        title: 'No downloads here',
                        message: _filter == 'all'
                            ? 'Add an authorized direct media URL to start downloading.'
                            : 'No tasks match the "$_filter" filter.',
                        actionLabel: 'Add Direct URL',
                        onAction: _showQuickAddDialog,
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final task = filtered[index];
                        final engine = ref.read(downloadEngineProvider);
                        return DownloadProgressCard(
                          task: task,
                          onPause: () => engine.pause(task.id),
                          onResume: () => engine.resume(task.id),
                          onRetry: () => engine.retry(task.id),
                          onCancel: () => engine.cancel(task.id),
                          onDelete: () => _confirmRemove(task),
                          onOpen: () => context.go('/library'),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Download> _applyFilter(List<Download> items) {
    switch (_filter) {
      case 'active':
        return items
            .where((t) =>
                t.status == 'DOWNLOADING' ||
                t.status == 'PENDING' ||
                t.status == 'VALIDATING' ||
                t.status == 'READY' ||
                t.status == 'PAUSED')
            .toList();
      case 'completed':
        return items.where((t) => t.status == 'COMPLETED').toList();
      case 'failed':
        return items
            .where((t) => t.status == 'FAILED' || t.status == 'CANCELLED')
            .toList();
      default:
        return items;
    }
  }

  Future<void> _confirmRemove(Download task) async {
    bool deleteFile = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Remove download?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Remove "${task.title}" from your download list?'),
              const SizedBox(height: 10),
              if (task.status == 'COMPLETED')
                CheckboxListTile(
                  value: deleteFile,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Also delete downloaded file'),
                  onChanged: (v) => setLocal(() => deleteFile = v ?? false),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Remove'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      await ref
          .read(downloadEngineProvider)
          .removeTask(task.id, deleteFile: deleteFile);
    }
  }

  Future<void> _showQuickAddDialog() async {
    final urlCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Direct Media URL'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlCtrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Direct HTTPS URL',
                hintText: 'https://example.com/video.mp4',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'File name (optional)',
                hintText: 'my_video.mp4',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Download'),
          ),
        ],
      ),
    );

    if (added == true && urlCtrl.text.trim().isNotEmpty) {
      final url = urlCtrl.text.trim();
      final uri = Uri.tryParse(url);
      final fallbackName = (uri != null && uri.pathSegments.isNotEmpty)
          ? uri.pathSegments.last
          : 'media_${DateTime.now().millisecondsSinceEpoch}.mp4';
      final result = await ref.read(downloadEngineProvider).enqueue(
            url: url,
            title: titleCtrl.text.trim().isNotEmpty
                ? titleCtrl.text.trim()
                : fallbackName,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message)),
        );
      }
    }
    urlCtrl.dispose();
    titleCtrl.dispose();
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}
