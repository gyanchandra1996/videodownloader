import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/database/app_database.dart';
import '../../providers/app_providers.dart';

class AudioPlayerScreen extends ConsumerStatefulWidget {
  final String mediaId;

  const AudioPlayerScreen({super.key, required this.mediaId});

  @override
  ConsumerState<AudioPlayerScreen> createState() => _AudioPlayerScreenState();
}

class _AudioPlayerScreenState extends ConsumerState<AudioPlayerScreen> {
  final _player = AudioPlayer();
  MediaFile? _media;
  bool _loading = true;
  String? _error;
  double _speed = 1.0;

  @override
  void initState() {
    super.initState();
    _initAudio();
  }

  Future<void> _initAudio() async {
    final all = await ref.read(databaseProvider).getAllMediaFiles();
    final media = all.where((m) => m.id == widget.mediaId).firstOrNull;
    if (media == null) {
      setState(() {
        _loading = false;
        _error = 'Audio file not found.';
      });
      return;
    }
    if (!await File(media.path).exists()) {
      setState(() {
        _loading = false;
        _error = 'File does not exist at ${media.path}';
      });
      return;
    }
    try {
      await _player.setFilePath(media.path);
      if (media.lastPositionMs > 2000) {
        await _player.seek(Duration(milliseconds: media.lastPositionMs));
      }
      await _player.play();
      if (mounted) {
        setState(() {
          _media = media;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not play audio: $e';
        });
      }
    }
  }

  @override
  void dispose() {
    final m = _media;
    if (m != null) {
      ref
          .read(databaseProvider)
          .updateMediaPosition(m.id, _player.position.inMilliseconds);
    }
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Audio Player')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 210,
                        height: 210,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              theme.colorScheme.primary,
                              AppColors.softPurple,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(32),
                        ),
                        child: const Icon(
                          Icons.music_note_rounded,
                          size: 96,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        _media?.title ?? 'Audio Track',
                        style: theme.textTheme.titleLarge,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        Formatters.formatBytes(_media?.fileSize ?? 0),
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 28),
                      StreamBuilder<Duration>(
                        stream: _player.positionStream,
                        builder: (context, posSnap) {
                          final pos = posSnap.data ?? Duration.zero;
                          final dur = _player.duration ?? Duration.zero;
                          final max = dur.inMilliseconds > 0
                              ? dur.inMilliseconds.toDouble()
                              : 1.0;
                          final val = pos.inMilliseconds
                              .clamp(0, dur.inMilliseconds)
                              .toDouble();
                          return Column(
                            children: [
                              Slider(
                                value: val,
                                min: 0,
                                max: max,
                                onChanged: (v) => _player.seek(
                                  Duration(milliseconds: v.round()),
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(Formatters.formatDuration(pos)),
                                    Text(Formatters.formatDuration(dur)),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 18),
                      StreamBuilder<PlayerState>(
                        stream: _player.playerStateStream,
                        builder: (context, snap) {
                          final playing = snap.data?.playing ?? false;
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                iconSize: 34,
                                icon: const Icon(Icons.replay_10_rounded),
                                onPressed: () => _player.seek(
                                  _player.position - const Duration(seconds: 10),
                                ),
                              ),
                              const SizedBox(width: 14),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  shape: const CircleBorder(),
                                  padding: const EdgeInsets.all(18),
                                ),
                                onPressed: () =>
                                    playing ? _player.pause() : _player.play(),
                                child: Icon(
                                  playing
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 34,
                                ),
                              ),
                              const SizedBox(width: 14),
                              IconButton(
                                iconSize: 34,
                                icon: const Icon(Icons.forward_10_rounded),
                                onPressed: () => _player.seek(
                                  _player.position + const Duration(seconds: 10),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 18),
                      SegmentedButton<double>(
                        segments: const [
                          ButtonSegment(value: 0.75, label: Text('0.75x')),
                          ButtonSegment(value: 1.0, label: Text('1x')),
                          ButtonSegment(value: 1.25, label: Text('1.25x')),
                          ButtonSegment(value: 1.5, label: Text('1.5x')),
                        ],
                        selected: {_speed},
                        onSelectionChanged: (sel) {
                          final next = sel.first;
                          setState(() => _speed = next);
                          _player.setSpeed(next);
                        },
                      ),
                    ],
                  ),
                ),
    );
  }
}
