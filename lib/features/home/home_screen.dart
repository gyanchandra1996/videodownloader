import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/url_security.dart';
import '../../domain/models/platform_result.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/download_progress_card.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/platform_card.dart';
import '../../shared/widgets/platform_result_sheet.dart';
import '../../shared/widgets/playlist_card.dart';
import '../../shared/widgets/storage_info_card.dart';
import '../../shared/widgets/url_input_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _urlController = TextEditingController();
  String? _detectedPlatform;
  String? _errorText;
  bool _isAnalyzing = false;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _onUrlChanged(String value) {
    final analyzer = ref.read(urlAnalyzerProvider);
    setState(() {
      _errorText = null;
      _detectedPlatform = value.trim().isEmpty
          ? null
          : analyzer.detectPlatformName(value);
    });
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Clipboard is empty.')),
        );
      }
      return;
    }
    final extracted = UrlSecurity.extractUrl(text) ?? text;
    _urlController.text = extracted;
    _urlController.selection = TextSelection.fromPosition(
      TextPosition(offset: extracted.length),
    );
    _onUrlChanged(extracted);
  }

  void _clearInput() {
    _urlController.clear();
    setState(() {
      _detectedPlatform = null;
      _errorText = null;
    });
  }

  Future<void> _analyzeUrl([String? overrideUrl]) async {
    final input = (overrideUrl ?? _urlController.text).trim();
    if (input.isEmpty) {
      setState(() => _errorText = 'Please enter or paste a URL first.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isAnalyzing = true;
      _errorText = null;
    });

    try {
      final result = await ref.read(urlAnalyzerProvider).analyze(input);
      if (!mounted) return;
      _showResultSheet(result);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorText = 'Could not analyze URL: $e');
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  void _showResultSheet(PlatformResult result) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PlatformResultSheet(
        result: result,
        onDownload: (option) async {
          final enqueue = await ref.read(downloadEngineProvider).enqueue(
                url: option.url,
                title: result.title ?? 'media_download',
                platformName: result.platformName,
                mimeType: option.mimeType,
                expectedBytes: option.fileSize,
              );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(enqueue.message)),
          );
          if (enqueue.started) {
            context.go('/downloads');
          }
        },
        onOpenBrowser: () {
          context.push(
            '/browser?url=${Uri.encodeComponent(result.originalUrl)}',
          );
        },
        onOpenExternal: () {
          ref.read(mediaLibraryServiceProvider).openExternalUrl(result.originalUrl);
        },
        onOpenPlaylist: result.isPlaylist && result.playlistId != null
            ? () {
                context.push(
                  '/youtube-playlist?id=${Uri.encodeComponent(result.playlistId!)}&url=${Uri.encodeComponent(result.originalUrl)}',
                );
              }
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final downloads = ref.watch(downloadsStreamProvider).valueOrNull ?? const [];
    final mediaFiles = ref.watch(mediaFilesStreamProvider).valueOrNull ?? const [];
    final playlists = ref.watch(playlistsStreamProvider).valueOrNull ?? const [];
    final totalBytes = ref.watch(totalStorageBytesProvider);
    final activeCount = ref.watch(activeDownloadsCountProvider);

    final recentDownloads = downloads.take(3).toList();
    final quickPlaylists = playlists.take(2).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            AppHeader(
              showLogo: true,
              title: 'MediaFlow',
              subtitle: '${_greeting()} • All-in-One Media Manager',
              trailing: IconButton.filledTonal(
                onPressed: () => context.push('/browser'),
                tooltip: 'In-App Browser',
                icon: const Icon(Icons.language_rounded),
              ),
            ),
            const SizedBox(height: 18),
            UrlInputCard(
              controller: _urlController,
              detectedPlatform: _detectedPlatform,
              errorText: _errorText,
              isAnalyzing: _isAnalyzing,
              onPaste: _pasteFromClipboard,
              onClear: _clearInput,
              onAnalyze: _analyzeUrl,
              onChanged: _onUrlChanged,
            ),
            const SizedBox(height: 14),
            StorageInfoCard(
              totalBytes: totalBytes,
              fileCount: mediaFiles.length,
              activeDownloads: activeCount,
              onTap: () => context.go('/library'),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Platforms', style: theme.textTheme.titleLarge),
                TextButton(
                  onPressed: () => context.push('/browser'),
                  child: const Text('Open Browser'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 108,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  PlatformCard(
                    name: 'YouTube',
                    icon: Icons.play_arrow_rounded,
                    color: AppColors.youtube,
                    badge: 'Playlists',
                    onTap: () => context.go('/playlists'),
                  ),
                  const SizedBox(width: 10),
                  PlatformCard(
                    name: 'Direct MP4',
                    icon: Icons.movie_rounded,
                    color: AppColors.electricBlue,
                    badge: 'Download',
                    onTap: () {
                      _urlController.text = 'https://';
                      _onUrlChanged(_urlController.text);
                    },
                  ),
                  const SizedBox(width: 10),
                  PlatformCard(
                    name: 'Direct MP3',
                    icon: Icons.music_note_rounded,
                    color: AppColors.softPurple,
                    badge: 'Download',
                    onTap: () {
                      _urlController.text = 'https://';
                      _onUrlChanged(_urlController.text);
                    },
                  ),
                  const SizedBox(width: 10),
                  PlatformCard(
                    name: 'Instagram',
                    icon: Icons.camera_alt_rounded,
                    color: AppColors.instagram,
                    badge: 'Preview',
                    onTap: () => context.push(
                      '/browser?url=${Uri.encodeComponent("https://www.instagram.com")}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  PlatformCard(
                    name: 'Facebook',
                    icon: Icons.public_rounded,
                    color: AppColors.facebook,
                    badge: 'Preview',
                    onTap: () => context.push(
                      '/browser?url=${Uri.encodeComponent("https://m.facebook.com")}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  PlatformCard(
                    name: 'X / Twitter',
                    icon: Icons.tag_rounded,
                    color: AppColors.twitter,
                    badge: 'Preview',
                    onTap: () => context.push(
                      '/browser?url=${Uri.encodeComponent("https://x.com")}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  PlatformCard(
                    name: 'Vimeo',
                    icon: Icons.videocam_rounded,
                    color: AppColors.vimeo,
                    badge: 'Preview',
                    onTap: () => context.push(
                      '/browser?url=${Uri.encodeComponent("https://vimeo.com")}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  PlatformCard(
                    name: 'Drive',
                    icon: Icons.cloud_outlined,
                    color: AppColors.googleDrive,
                    badge: 'Auth',
                    onTap: () => context.push(
                      '/browser?url=${Uri.encodeComponent("https://drive.google.com")}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  PlatformCard(
                    name: 'Telegram',
                    icon: Icons.send_rounded,
                    color: AppColors.telegram,
                    badge: 'Preview',
                    onTap: () => context.push(
                      '/browser?url=${Uri.encodeComponent("https://telegram.org")}',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Recent Downloads', style: theme.textTheme.titleLarge),
                if (downloads.isNotEmpty)
                  TextButton(
                    onPressed: () => context.go('/downloads'),
                    child: const Text('See All'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (recentDownloads.isEmpty)
              const Card(
                child: EmptyStateWidget(
                  icon: Icons.download_for_offline_outlined,
                  title: 'No downloads yet',
                  message:
                      'Paste an authorized direct MP4/MP3 link above or import local media in Library.',
                ),
              )
            else
              ...recentDownloads.map(
                (task) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: DownloadProgressCard(
                    task: task,
                    onPause: () => ref.read(downloadEngineProvider).pause(task.id),
                    onResume: () => ref.read(downloadEngineProvider).resume(task.id),
                    onRetry: () => ref.read(downloadEngineProvider).retry(task.id),
                    onCancel: () => ref.read(downloadEngineProvider).cancel(task.id),
                    onOpen: () => context.go('/library'),
                  ),
                ),
              ),
            if (quickPlaylists.isNotEmpty) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Quick Playlists', style: theme.textTheme.titleLarge),
                  TextButton(
                    onPressed: () => context.go('/playlists'),
                    child: const Text('Manage'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...quickPlaylists.map(
                (pl) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PlaylistCard(
                    playlist: pl,
                    onTap: () => context.push('/playlists/${pl.id}'),
                    onMore: () => context.go('/playlists'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
