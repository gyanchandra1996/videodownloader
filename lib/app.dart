import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/services/settings_service.dart';
import 'core/theme/app_theme.dart';
import 'domain/adapters/youtube_adapter.dart';
import 'providers/app_providers.dart';

class MediaFlowApp extends ConsumerStatefulWidget {
  const MediaFlowApp({super.key});

  @override
  ConsumerState<MediaFlowApp> createState() => _MediaFlowAppState();
}

class _MediaFlowAppState extends ConsumerState<MediaFlowApp> {
  StreamSubscription<String>? _shareSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initServices();
    });
  }

  Future<void> _initServices() async {
    await ref.read(notificationServiceProvider).init();
    await ref.read(downloadEngineProvider).restoreTasksOnStartup();

    final shareService = ref.read(shareIntentServiceProvider);
    final initialUrl = await shareService.consumeInitialSharedUrl();
    if (initialUrl != null) {
      _handleIncomingSharedUrl(initialUrl);
    }

    _shareSub = shareService.sharedUrlStream.listen(_handleIncomingSharedUrl);
  }

  void _handleIncomingSharedUrl(String url) {
    final router = ref.read(appRouterProvider);
    final uri = Uri.tryParse(url);
    if (uri != null) {
      final ytPlaylistId = YouTubeAdapter.extractPlaylistId(uri);
      if (ytPlaylistId != null && YouTubeAdapter().canHandle(uri)) {
        router.push(
          '/youtube-playlist?id=${Uri.encodeComponent(ytPlaylistId)}&url=${Uri.encodeComponent(url)}',
        );
        return;
      }
    }
    router.go('/home');
    router.push('/browser?url=${Uri.encodeComponent(url)}');
  }

  @override
  void dispose() {
    _shareSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'MediaFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(primary: settings.accentColor),
      darkTheme: AppTheme.dark(primary: settings.accentColor),
      themeMode: settings.themeMode,
      routerConfig: router,
    );
  }
}
