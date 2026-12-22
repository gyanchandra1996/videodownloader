import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../data/database/app_database.dart';
import '../../domain/adapters/youtube_adapter.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/playlist_card.dart';

class PlaylistsScreen extends ConsumerStatefulWidget {
  const PlaylistsScreen({super.key});

  @override
  ConsumerState<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends ConsumerState<PlaylistsScreen> {
  String _search = '';
  String _filter = 'all'; // 'all' | 'youtube' | 'local'
  final _uuid = const Uuid();

  @override
  Widget build(BuildContext context) {
    final asyncPlaylists = ref.watch(playlistsStreamProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(
                title: 'Playlists',
                subtitle: 'Local collections & YouTube metadata',
                trailing: PopupMenuButton<String>(
                  tooltip: 'Add playlist',
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 26),
                  onSelected: (value) {
                    if (value == 'local') {
                      _createLocalPlaylistDialog();
                    } else if (value == 'youtube') {
                      _importYouTubePlaylistDialog();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'local',
                      child: ListTile(
                        leading: Icon(Icons.queue_music_rounded),
                        title: Text('New Local Playlist'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem(
                      value: 'youtube',
                      child: ListTile(
                        leading: Icon(Icons.playlist_play_rounded,
                            color: AppColors.youtube),
                        title: Text('Import YouTube Playlist'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (v) => setState(() => _search = v.trim()),
                decoration: const InputDecoration(
                  hintText: 'Search playlists...',
                  prefixIcon: Icon(Icons.search_rounded, size: 20),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _filter == 'all',
                    onSelected: (_) => setState(() => _filter = 'all'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('YouTube Metadata'),
                    selected: _filter == 'youtube',
                    onSelected: (_) => setState(() => _filter = 'youtube'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Local'),
                    selected: _filter == 'local',
                    onSelected: (_) => setState(() => _filter = 'local'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: asyncPlaylists.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error: $e')),
                  data: (all) {
                    final filtered = all.where((p) {
                      if (_filter != 'all' && p.sourceType != _filter) {
                        return false;
                      }
                      if (_search.isNotEmpty &&
                          !p.title
                              .toLowerCase()
                              .contains(_search.toLowerCase())) {
                        return false;
                      }
                      return true;
                    }).toList();

                    if (filtered.isEmpty) {
                      return EmptyStateWidget(
                        icon: Icons.playlist_play_rounded,
                        title: 'No playlists yet',
                        message:
                            'Create a local playlist for downloaded media or import a YouTube playlist URL for official metadata browsing.',
                        actionLabel: 'Import YouTube Playlist',
                        onAction: _importYouTubePlaylistDialog,
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final pl = filtered[i];
                        return PlaylistCard(
                          playlist: pl,
                          onTap: () => context.push('/playlists/${pl.id}'),
                          onMore: () => _showPlaylistMenu(pl),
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

  Future<void> _createLocalPlaylistDialog() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Local Playlist'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Playlist title'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      await ref.read(databaseProvider).upsertPlaylist(
            PlaylistsCompanion.insert(
              id: _uuid.v4(),
              title: ctrl.text.trim(),
              sourceType: const Value('local'),
            ),
          );
    }
    ctrl.dispose();
  }

  Future<void> _importYouTubePlaylistDialog() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import YouTube Playlist'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                hintText: 'https://youtube.com/playlist?list=...',
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Uses the official YouTube Data API v3 for metadata & playlist management. Configure your API key in Settings.',
              style: TextStyle(fontSize: 12),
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
            child: const Text('Load'),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      final raw = ctrl.text.trim();
      final uri = Uri.tryParse(raw);
      final id = uri != null ? YouTubeAdapter.extractPlaylistId(uri) : raw;
      if (id == null || id.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not find a valid YouTube playlist ID.')),
          );
        }
      } else if (mounted) {
        context.push(
          '/youtube-playlist?id=${Uri.encodeComponent(id)}&url=${Uri.encodeComponent(raw)}',
        );
      }
    }
    ctrl.dispose();
  }

  void _showPlaylistMenu(Playlist pl) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('Rename'),
              onTap: () async {
                Navigator.pop(ctx);
                final ctrl = TextEditingController(text: pl.title);
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (dctx) => AlertDialog(
                    title: const Text('Rename Playlist'),
                    content: TextField(controller: ctrl, autofocus: true),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dctx, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dctx, true),
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                );
                if (ok == true && ctrl.text.trim().isNotEmpty) {
                  await ref
                      .read(databaseProvider)
                      .renamePlaylist(pl.id, ctrl.text.trim());
                }
                ctrl.dispose();
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.error),
              title: const Text('Delete',
                  style: TextStyle(color: AppColors.error)),
              onTap: () async {
                Navigator.pop(ctx);
                await ref.read(databaseProvider).deletePlaylist(pl.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}
