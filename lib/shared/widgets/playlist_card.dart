import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../data/database/app_database.dart';

class PlaylistCard extends StatelessWidget {
  final Playlist playlist;
  final VoidCallback onTap;
  final VoidCallback onMore;

  const PlaylistCard({
    super.key,
    required this.playlist,
    required this.onTap,
    required this.onMore,
  });

  bool get _isYouTube => playlist.sourceType == 'youtube';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badgeColor = _isYouTube ? AppColors.youtube : theme.colorScheme.primary;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: playlist.thumbnail != null &&
                        playlist.thumbnail!.startsWith('http')
                    ? Image.network(
                        playlist.thumbnail!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(
                          _isYouTube
                              ? Icons.playlist_play_rounded
                              : Icons.queue_music_rounded,
                          color: badgeColor,
                          size: 32,
                        ),
                      )
                    : Icon(
                        _isYouTube
                            ? Icons.playlist_play_rounded
                            : Icons.queue_music_rounded,
                        color: badgeColor,
                        size: 32,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _isYouTube ? 'YOUTUBE METADATA' : 'LOCAL PLAYLIST',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      playlist.title,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (playlist.channelTitle != null &&
                        playlist.channelTitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        playlist.channelTitle!,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ] else if (playlist.description != null &&
                        playlist.description!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        playlist.description!,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.more_vert_rounded, size: 20),
                onPressed: onMore,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
