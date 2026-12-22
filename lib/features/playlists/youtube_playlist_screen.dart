import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/database/app_database.dart';
import '../../providers/app_providers.dart';
import '../../services/youtube_api_service.dart';
import '../../shared/widgets/error_state_widget.dart';
import '../../shared/widgets/loading_widget.dart';

class YouTubePlaylistScreen extends ConsumerStatefulWidget {
  final String playlistId;
  final String? originalUrl;

  const YouTubePlaylistScreen({
    super.key,
    required this.playlistId,
    this.originalUrl,
  });

  @override
  ConsumerState<YouTubePlaylistScreen> createState() =>
      _YouTubePlaylistScreenState();
}

class _YouTubePlaylistScreenState extends ConsumerState<YouTubePlaylistScreen> {
  bool _loading = true;
  bool _loadingMore = false;
  bool _missingKey = false;
  String? _error;
  String _title = 'YouTube Playlist';
  String? _description;
  String? _thumbnail;
  String? _channelTitle;
  String? _nextPageToken;
  String _search = '';
  final List<YouTubeVideoItem> _items = [];
  final Set<String> _selectedIds = {};
  final _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    _fetchFirstPage();
  }

  Future<void> _fetchFirstPage() async {
    setState(() {
      _loading = true;
      _error = null;
      _missingKey = false;
    });
    try {
      final result = await ref
          .read(youtubeApiServiceProvider)
          .fetchPlaylist(widget.playlistId);
      if (!mounted) return;
      setState(() {
        _title = result.title;
        _description = result.description;
        _thumbnail = result.thumbnail;
        _channelTitle = result.channelTitle;
        _nextPageToken = result.nextPageToken;
        _items
          ..clear()
          ..addAll(result.items);
        _loading = false;
      });
    } on YouTubeApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
        _missingKey = e.missingApiKey;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _loadMore() async {
    if (_nextPageToken == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final result = await ref.read(youtubeApiServiceProvider).fetchPlaylist(
            widget.playlistId,
            pageToken: _nextPageToken,
          );
      if (!mounted) return;
      setState(() {
        _items.addAll(result.items);
        _nextPageToken = result.nextPageToken;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _saveLocally() async {
    final db = ref.read(databaseProvider);
    final existing = await db.getPlaylistBySourceId(widget.playlistId);
    final playlistDbId = existing?.id ?? _uuid.v4();

    await db.upsertPlaylist(
      PlaylistsCompanion.insert(
        id: playlistDbId,
        title: _title,
        description: Value(_description),
        thumbnail: Value(_thumbnail),
        sourceType: const Value('youtube'),
        sourceId: Value(widget.playlistId),
        channelTitle: Value(_channelTitle),
      ),
    );

    final companions = _items
        .map(
          (item) => PlaylistItemsCompanion.insert(
            id: _uuid.v4(),
            playlistId: playlistDbId,
            position: Value(item.position),
            externalVideoId: Value(item.videoId),
            title: Value(item.title),
            thumbnail: Value(item.thumbnail),
            channelTitle: Value(item.channelTitle),
            durationSeconds: Value(item.durationSeconds),
          ),
        )
        .toList();

    await db.replacePlaylistItems(playlistDbId, companions);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved "$_title" (${_items.length} items) locally.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _items.where((v) {
      if (_search.isEmpty) return true;
      return v.title.toLowerCase().contains(_search.toLowerCase()) ||
          (v.channelTitle ?? '').toLowerCase().contains(_search.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(_title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (_items.isNotEmpty)
            IconButton(
              tooltip: 'Save playlist locally',
              icon: const Icon(Icons.bookmark_add_outlined),
              onPressed: _saveLocally,
            ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _fetchFirstPage,
          ),
        ],
      ),
      body: _loading
          ? const LoadingWidget(message: 'Loading YouTube playlist metadata...')
          : _error != null
              ? ErrorStateWidget(
                  title: _missingKey
                      ? 'YouTube API Key Needed'
                      : 'Unable to load playlist',
                  message: _error!,
                  retryLabel: _missingKey ? 'Open Settings' : 'Retry',
                  onRetry: _missingKey
                      ? () => context.go('/settings')
                      : _fetchFirstPage,
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.youtube.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.youtube.withValues(alpha: 0.25),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.info_outline_rounded,
                                    color: AppColors.youtube, size: 18),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Official YouTube metadata view. Select videos to open in YouTube.',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                              ],
                            ),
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
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              TextButton(
                                onPressed: () => setState(() {
                                  _selectedIds
                                    ..clear()
                                    ..addAll(filtered.map((e) => e.videoId));
                                }),
                                child: const Text('Select All'),
                              ),
                              TextButton(
                                onPressed: () => setState(_selectedIds.clear),
                                child: const Text('Deselect All'),
                              ),
                              const Spacer(),
                              Text(
                                '${_items.length} videos',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount:
                            filtered.length + (_nextPageToken != null ? 1 : 0),
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          if (i == filtered.length) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: _loadingMore
                                    ? const CircularProgressIndicator()
                                    : OutlinedButton(
                                        onPressed: _loadMore,
                                        child: const Text('Load More Videos'),
                                      ),
                              ),
                            );
                          }
                          final item = filtered[i];
                          final selected = _selectedIds.contains(item.videoId);
                          return Card(
                            child: ListTile(
                              leading: Checkbox(
                                value: selected,
                                onChanged: (_) => setState(() {
                                  if (selected) {
                                    _selectedIds.remove(item.videoId);
                                  } else {
                                    _selectedIds.add(item.videoId);
                                  }
                                }),
                              ),
                              title: Text(
                                item.title,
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
                                tooltip: 'Open in YouTube',
                                icon: const Icon(Icons.open_in_new_rounded),
                                onPressed: () => ref
                                    .read(mediaLibraryServiceProvider)
                                    .openExternalUrl(
                                      'https://www.youtube.com/watch?v=${item.videoId}',
                                    ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}
