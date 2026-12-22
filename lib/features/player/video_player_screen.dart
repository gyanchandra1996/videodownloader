import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../core/utils/formatters.dart';
import '../../data/database/app_database.dart';
import '../../providers/app_providers.dart';

class VideoPlayerScreen extends ConsumerStatefulWidget {
  final String mediaId;

  const VideoPlayerScreen({super.key, required this.mediaId});

  @override
  ConsumerState<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen> {
  VideoPlayerController? _controller;
  MediaFile? _media;
  bool _loading = true;
  String? _error;
  bool _showControls = true;
  bool _isFullscreen = false;
  double _speed = 1.0;
  double _volume = 1.0;
  Timer? _savePosTimer;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    final all = await ref.read(databaseProvider).getAllMediaFiles();
    final media = all.where((m) => m.id == widget.mediaId).firstOrNull;
    if (media == null) {
      setState(() {
        _loading = false;
        _error = 'Media file not found in database.';
      });
      return;
    }

    final file = File(media.path);
    if (!await file.exists()) {
      setState(() {
        _loading = false;
        _error = 'File does not exist at ${media.path}';
      });
      return;
    }

    final ctrl = VideoPlayerController.file(file);
    try {
      await ctrl.initialize();
      if (media.lastPositionMs > 2000 &&
          media.lastPositionMs < ctrl.value.duration.inMilliseconds - 2000) {
        await ctrl.seekTo(Duration(milliseconds: media.lastPositionMs));
      }
      ctrl.addListener(() {
        if (mounted) setState(() {});
      });
      await ctrl.play();

      _savePosTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        _persistPosition();
      });

      if (mounted) {
        setState(() {
          _media = media;
          _controller = ctrl;
          _loading = false;
        });
      }
    } catch (e) {
      await ctrl.dispose();
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not play video: $e';
        });
      }
    }
  }

  Future<void> _persistPosition() async {
    final ctrl = _controller;
    final media = _media;
    if (ctrl == null || media == null || !ctrl.value.isInitialized) return;
    await ref
        .read(databaseProvider)
        .updateMediaPosition(media.id, ctrl.value.position.inMilliseconds);
  }

  Future<void> _toggleFullscreen() async {
    setState(() => _isFullscreen = !_isFullscreen);
    if (_isFullscreen) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
    }
  }

  @override
  void dispose() {
    _savePosTimer?.cancel();
    _persistPosition();
    _controller?.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _isFullscreen
          ? null
          : AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              title: Text(
                _media?.title ?? 'Video Player',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : GestureDetector(
                  onTap: () => setState(() => _showControls = !_showControls),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Center(
                        child: AspectRatio(
                          aspectRatio: ctrl!.value.aspectRatio > 0
                              ? ctrl.value.aspectRatio
                              : 16 / 9,
                          child: VideoPlayer(ctrl),
                        ),
                      ),
                      if (_showControls) _buildOverlay(ctrl),
                    ],
                  ),
                ),
    );
  }

  Widget _buildOverlay(VideoPlayerController ctrl) {
    final pos = ctrl.value.position;
    final dur = ctrl.value.duration;
    final maxMs = dur.inMilliseconds > 0 ? dur.inMilliseconds.toDouble() : 1.0;
    final curMs = pos.inMilliseconds.clamp(0, dur.inMilliseconds).toDouble();

    return Container(
      color: Colors.black.withValues(alpha: 0.42),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                iconSize: 38,
                color: Colors.white,
                icon: const Icon(Icons.replay_10_rounded),
                onPressed: () =>
                    ctrl.seekTo(pos - const Duration(seconds: 10)),
              ),
              const SizedBox(width: 18),
              IconButton(
                iconSize: 60,
                color: Colors.white,
                icon: Icon(
                  ctrl.value.isPlaying
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_filled_rounded,
                ),
                onPressed: () {
                  if (ctrl.value.isPlaying) {
                    ctrl.pause();
                  } else {
                    ctrl.play();
                  }
                },
              ),
              const SizedBox(width: 18),
              IconButton(
                iconSize: 38,
                color: Colors.white,
                icon: const Icon(Icons.forward_10_rounded),
                onPressed: () =>
                    ctrl.seekTo(pos + const Duration(seconds: 10)),
              ),
            ],
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              children: [
                Slider(
                  value: curMs,
                  min: 0,
                  max: maxMs,
                  onChanged: (v) =>
                      ctrl.seekTo(Duration(milliseconds: v.round())),
                ),
                Row(
                  children: [
                    Text(
                      '${Formatters.formatDuration(pos)} / ${Formatters.formatDuration(dur)}',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                    const Spacer(),
                    PopupMenuButton<double>(
                      initialValue: _speed,
                      tooltip: 'Playback speed',
                      onSelected: (s) {
                        setState(() => _speed = s);
                        ctrl.setPlaybackSpeed(s);
                      },
                      itemBuilder: (_) => const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]
                          .map((s) => PopupMenuItem(
                                value: s,
                                child: Text('${s}x'),
                              ))
                          .toList(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          '${_speed}x',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      color: Colors.white,
                      icon: Icon(
                        _volume == 0
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                      ),
                      onPressed: () {
                        setState(() => _volume = _volume == 0 ? 1.0 : 0.0);
                        ctrl.setVolume(_volume);
                      },
                    ),
                    IconButton(
                      color: Colors.white,
                      icon: Icon(
                        _isFullscreen
                            ? Icons.fullscreen_exit_rounded
                            : Icons.fullscreen_rounded,
                      ),
                      onPressed: _toggleFullscreen,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
