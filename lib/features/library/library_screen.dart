import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/database/app_database.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/media_grid_card.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String _category = 'all';
  String _sortBy = 'date';
  String _search = '';
  bool _isGrid = true;

  @override
  Widget build(BuildContext context) {
    final asyncMedia = ref.watch(mediaFilesStreamProvider);
    final favoriteIds = ref.watch(favoriteIdsStreamProvider).valueOrNull ?? {};

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: 'My Library',
                subtitle: 'Local videos, audio & favorites',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: _isGrid ? 'List view' : 'Grid view',
                      icon: Icon(
                        _isGrid
                            ? Icons.view_list_rounded
                            : Icons.grid_view_rounded,
                      ),
                      onPressed: () => setState(() => _isGrid = !_isGrid),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Import local media',
                      icon: const Icon(Icons.add_rounded),
                      onPressed: _importMedia,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v.trim()),
                      decoration: const InputDecoration(
                        hintText: 'Search library...',
                        prefixIcon: Icon(Icons.search_rounded, size: 20),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    tooltip: 'Sort',
                    icon: const Icon(Icons.sort_rounded),
                    onSelected: (v) => setState(() => _sortBy = v),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'date', child: Text('Newest first')),
                      PopupMenuItem(value: 'name', child: Text('Name (A-Z)')),
                      PopupMenuItem(value: 'size', child: Text('Largest first')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _catChip('all', 'All Media'),
                    _catChip('videos', 'Videos'),
                    _catChip('audio', 'Audio'),
                    _catChip('favorites', 'Favorites'),
                    _catChip('recent', 'Recently Added'),
                    _catChip('large', 'Large Files'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: asyncMedia.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (all) {
                    final filtered = _filterAndSort(all, favoriteIds);
                    if (filtered.isEmpty) {
                      return EmptyStateWidget(
                        icon: Icons.video_library_outlined,
                        title: 'Library is empty',
                        message:
                            'Download authorized direct media or import local videos & audio from your device.',
                        actionLabel: 'Import Media',
                        onAction: _importMedia,
                      );
                    }

                    if (_isGrid) {
                      return GridView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.92,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final item = filtered[i];
                          return MediaGridCard(
                            media: item,
                            isFavorite: favoriteIds.contains(item.id),
                            onTap: () => _openMedia(item),
                            onToggleFavorite: () => ref
                                .read(mediaLibraryServiceProvider)
                                .toggleFavorite(item.id),
                            onMore: () => _showMediaMenu(item),
                          );
                        },
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final item = filtered[i];
                        final isAudio =
                            item.mimeType.toLowerCase().startsWith('audio/');
                        final isFav = favoriteIds.contains(item.id);
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: (isAudio
                                      ? AppColors.softPurple
                                      : AppColors.electricBlue)
                                  .withValues(alpha: 0.14),
                              child: Icon(
                                isAudio
                                    ? Icons.music_note_rounded
                                    : Icons.movie_rounded,
                                color: isAudio
                                    ? AppColors.softPurple
                                    : AppColors.electricBlue,
                              ),
                            ),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${Formatters.formatBytes(item.fileSize)} • ${Formatters.formatDate(item.createdAt)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    isFav
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    color: isFav ? AppColors.roseAccent : null,
                                  ),
                                  onPressed: () => ref
                                      .read(mediaLibraryServiceProvider)
                                      .toggleFavorite(item.id),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.more_vert_rounded),
                                  onPressed: () => _showMediaMenu(item),
                                ),
                              ],
                            ),
                            onTap: () => _openMedia(item),
                          ),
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

  Widget _catChip(String id, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _category == id,
        onSelected: (_) => setState(() => _category = id),
      ),
    );
  }

  List<MediaFile> _filterAndSort(List<MediaFile> all, Set<String> favIds) {
    var list = all.where((m) {
      if (_search.isNotEmpty &&
          !m.title.toLowerCase().contains(_search.toLowerCase())) {
        return false;
      }
      final mime = m.mimeType.toLowerCase();
      switch (_category) {
        case 'videos':
          return mime.startsWith('video/');
        case 'audio':
          return mime.startsWith('audio/');
        case 'favorites':
          return favIds.contains(m.id);
        case 'recent':
          return DateTime.now().difference(m.createdAt).inDays <= 7;
        case 'large':
          return m.fileSize >= 10 * 1024 * 1024;
        default:
          return true;
      }
    }).toList();

    switch (_sortBy) {
      case 'name':
        list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case 'size':
        list.sort((a, b) => b.fileSize.compareTo(a.fileSize));
        break;
      default:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return list;
  }

  Future<void> _importMedia() async {
    final count = await ref.read(mediaLibraryServiceProvider).importLocalMedia();
    if (mounted && count > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Imported $count file${count == 1 ? '' : 's'} to Library.')),
      );
    }
  }

  void _openMedia(MediaFile item) {
    if (item.mimeType.toLowerCase().startsWith('audio/')) {
      context.push('/player/audio/${item.id}');
    } else {
      context.push('/player/video/${item.id}');
    }
  }

  void _showMediaMenu(MediaFile item) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.play_arrow_rounded),
              title: const Text('Play'),
              onTap: () {
                Navigator.pop(ctx);
                _openMedia(item);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('Rename'),
              onTap: () {
                Navigator.pop(ctx);
                _renameDialog(item);
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_rounded),
              title: const Text('Share'),
              onTap: () {
                Navigator.pop(ctx);
                ref.read(mediaLibraryServiceProvider).shareMedia(item);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
              title: const Text('Delete', style: TextStyle(color: AppColors.error)),
              onTap: () {
                Navigator.pop(ctx);
                _deleteDialog(item);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _renameDialog(MediaFile item) async {
    final ctrl = TextEditingController(text: item.title);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Media'),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(mediaLibraryServiceProvider).renameMedia(item, ctrl.text);
    }
    ctrl.dispose();
  }

  Future<void> _deleteDialog(MediaFile item) async {
    bool deleteFromDisk = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Delete Media?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Remove "${item.title}" from MediaFlow?'),
              const SizedBox(height: 8),
              CheckboxListTile(
                value: deleteFromDisk,
                contentPadding: EdgeInsets.zero,
                title: const Text('Also delete file from device storage'),
                onChanged: (v) => setLocal(() => deleteFromDisk = v ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await ref
          .read(mediaLibraryServiceProvider)
          .deleteMedia(item, deleteFromDisk: deleteFromDisk);
    }
  }
}
