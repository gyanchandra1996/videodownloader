import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/database/app_database.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/empty_state_widget.dart';

class PlaylistDetailScreen extends ConsumerStatefulWidget {
  final String playlistId;

  const PlaylistDetailScreen({super.key, required this.playlistId});

  @override
  ConsumerState<PlaylistDetailScreen> createState() =>
      _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends ConsumerState<PlaylistDetailScreen> {
  Playlist? _playlist;
  String _search = '';
  final Set<String> _selectedIds = {};
  final _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    _loadPlaylist();
  }

  Future<void> _loadPlaylist() async {
    final db = ref.read(databaseProvider);
    final pl = await db.getPlaylistById(widget.playlistId);
    if (pl != null) {
      await db.markPlaylistOpened(pl.id);
    }
    if (mounted) {
      setState(() => _playlist = pl);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pl = _playlist;
    if (pl == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final isYouTube = pl.sourceType == 'youtube';
    final asyncItems = ref.watch(playlistItemsStreamProvider(pl.id));
    final allMedia = ref.watch(mediaFilesStreamProvider).valueOrNull ?? const [];
    final mediaById = {for (final m in allMedia) m.id: m};

    return Scaffold(
      appBar: AppBar(
        title: Text(pl.title),
        actions: [
          if (isYouTube && pl.sourceId != null)
            IconButton(
              tooltip: 'Refresh from YouTube API',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () {
                context.push(
                  '/youtube-playlist?id=${Uri.encodeComponent(pl.sourceId!)}',
                );
              },
            ),
          if (!isYouTube)
            IconButton(
              tooltip: 'Add local media',
              icon: const Icon(Icons.add_rounded),
              onPressed: () => _showAddLocalMediaDialog(pl.id, allMedia),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: (isYouTube
                                ? AppColors.youtube
                                : AppColors.electricBlue)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isYouTube
                            ? 'ONLINE METADATA ONLY'
                            : 'LOCALLY PLAYABLE PLAYLIST',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isYouTube
                              ? AppColors.youtube
                              : AppColors.electricBlue,
                        ),
                      ),
                    ),
                    if (_selectedIds.isNotEmpty) ...[
                      const Spacer(),
                      Text(
                        '${_selectedIds.length} selected',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  onChanged: (v) => setState(() => _search = v.trim()),
                  decoration: const InputDecoration(
                    hintText: 'Search inside playlist...',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: asyncItems.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (items) {
                final filtered = items.where((item) {
                  if (_search.isEmpty) return true;
                  final label = item.title ??
                      mediaById[item.mediaId]?.title ??
                      item.externalVideoId ??
                      '';
                  return label.toLowerCase().contains(_search.toLowerCase());
                }).toList();

                if (filtered.isEmpty) {
                  return EmptyStateWidget(
                    icon: Icons.queue_music_rounded,
                    title: 'No items in playlist',
                    message: isYouTube
                        ? 'Tap refresh to fetch items using your YouTube Data API key.'
                        : 'Add downloaded or imported local media to this playlist.',
                    actionLabel: isYouTube ? null : 'Add Local Media',
                    onAction: isYouTube
                        ? null
                        : () => _showAddLocalMediaDialog(pl.id, allMedia),
                  );
                }

                return Column(
                  children: [
                    if (isYouTube)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            TextButton(
                              onPressed: () => setState(() {
                                _selectedIds
                                  ..clear()
                                  ..addAll(filtered.map((e) => e.id));
                              }),
                              child: const Text('Select All'),
                            ),
                            TextButton(
                              onPressed: () => setState(_selectedIds.clear),
                              child: const Text('Deselect All'),
                            ),
                            const Spacer(),
                            if (_selectedIds.isNotEmpty)
                              FilledButton.tonalIcon(
                                onPressed: () {
                                  final first = filtered.firstWhere(
                                    (i) => _selectedIds.contains(i.id),
                                  );
                                  if (first.externalVideoId != null) {
                                    ref
                                        .read(mediaLibraryServiceProvider)
                                        .openExternalUrl(
                                          'https://www.youtube.com/watch?v=${first.externalVideoId}',
                                        );
                                  }
                                },
                                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                label: const Text('Open in YouTube'),
                              ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: isYouTube
                          ? ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (_, i) {
                                final item = filtered[i];
                                final selected = _selectedIds.contains(item.id);
                                return Card(
                                  child: ListTile(
                                    leading: Checkbox(
                                      value: selected,
                                      onChanged: (_) => setState(() {
                                        if (selected) {
                                          _selectedIds.remove(item.id);
                                        } else {
                                          _selectedIds.add(item.id);
                                        }
                                      }),
                                    ),
                                    title: Text(
                                      item.title ?? 'YouTube Video',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      [
                                        if (item.channelTitle != null)
                                          item.channelTitle!,
                                        if (item.durationSeconds > 0)
                                          Formatters.formatDurationSeconds(
                                              item.durationSeconds),
                                      ].join(' • '),
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.open_in_new_rounded),
                                      tooltip: 'Open in YouTube',
                                      onPressed: item.externalVideoId == null
                                          ? null
                                          : () => ref
                                              .read(mediaLibraryServiceProvider)
                                              .openExternalUrl(
                                                'https://www.youtube.com/watch?v=${item.externalVideoId}',
                                              ),
                                    ),
                                  ),
                                );
                              },
                            )
                          : ReorderableListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: filtered.length,
                              onReorder: (oldIndex, newIndex) async {
                                if (newIndex > oldIndex) newIndex -= 1;
                                final mutable = [...filtered];
                                final moved = mutable.removeAt(oldIndex);
                                mutable.insert(newIndex, moved);
                                await ref
                                    .read(databaseProvider)
                                    .reorderPlaylistItems(
                                      mutable.map((e) => e.id).toList(),
                                    );
                              },
                              itemBuilder: (_, i) {
                                final item = filtered[i];
                                final media = mediaById[item.mediaId];
                                return Card(
                                  key: ValueKey(item.id),
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: const Icon(Icons.drag_handle_rounded),
                                    title: Text(
                                      media?.title ?? item.title ?? 'Media item',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: media != null
                                        ? Text(
                                            Formatters.formatBytes(media.fileSize),
                                          )
                                        : null,
                                    trailing: IconButton(
                                      icon: const Icon(Icons.remove_circle_outline),
                                      onPressed: () => ref
                                          .read(databaseProvider)
                                          .deletePlaylistItem(item.id),
                                    ),
                                    onTap: media == null
                                        ? null
                                        : () {
                                            if (media.mimeType
                                                .startsWith('audio/')) {
                                              context.push(
                                                  '/player/audio/${media.id}');
                                            } else {
                                              context.push(
                                                  '/player/video/${media.id}');
                                            }
                                          },
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddLocalMediaDialog(
    String playlistId,
    List<MediaFile> allMedia,
  ) async {
    if (allMedia.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No local media found. Import files in Library first.'),
        ),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView.builder(
          shrinkWrap: true,
          padding: const EdgeInsets.all(12),
          itemCount: allMedia.length,
          itemBuilder: (_, i) {
            final m = allMedia[i];
            return ListTile(
              leading: Icon(
                m.mimeType.startsWith('audio/')
                    ? Icons.music_note_rounded
                    : Icons.movie_rounded,
              ),
              title: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(Formatters.formatBytes(m.fileSize)),
              onTap: () async {
                await ref.read(databaseProvider).addPlaylistItem(
                      PlaylistItemsCompanion.insert(
                        id: _uuid.v4(),
                        playlistId: playlistId,
                        mediaId: Value(m.id),
                        title: Value(m.title),
                        position: Value(i),
                      ),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
            );
          },
        ),
      ),
    );
  }
}
