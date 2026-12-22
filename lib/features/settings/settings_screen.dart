import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/settings_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/app_header.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _hasApiKey = false;

  @override
  void initState() {
    super.initState();
    _checkApiKey();
  }

  Future<void> _checkApiKey() async {
    final key = await ref.read(secureStorageProvider).getYouTubeApiKey();
    if (mounted) setState(() => _hasApiKey = key != null && key.isNotEmpty);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    final totalBytes = ref.watch(totalStorageBytesProvider);
    final mediaCount =
        ref.watch(mediaFilesStreamProvider).valueOrNull?.length ?? 0;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            const AppHeader(
              title: 'Settings',
              subtitle: 'Appearance, downloads, API & privacy',
            ),
            const SizedBox(height: 18),
            _SectionHeader('Appearance'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.palette_outlined),
                    title: const Text('Theme'),
                    subtitle: Text(_themeLabel(settings.themeMode)),
                    onTap: () => _pickTheme(settings.themeMode, notifier),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Accent Color',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 12,
                          children: AppColors.accentPresets.map((color) {
                            final selected =
                                AppSettingsNotifier.colorToArgb(color) ==
                                    settings.accentColorValue;
                            return GestureDetector(
                              onTap: () => notifier.setAccentColor(color),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: selected
                                      ? Border.all(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          width: 2.5,
                                        )
                                      : null,
                                ),
                                child: selected
                                    ? const Icon(
                                        Icons.check_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      )
                                    : null,
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _SectionHeader('Downloads'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.folder_outlined),
                    title: const Text('Download Location'),
                    subtitle: Text(
                      settings.customDownloadPath ?? 'Default app MediaFlow folder',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () async {
                      final dir = await FilePicker.platform.getDirectoryPath();
                      if (dir != null) {
                        await notifier.setCustomDownloadPath(dir);
                      }
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.speed_rounded),
                    title: const Text('Max Concurrent Downloads'),
                    subtitle: Text('${settings.maxConcurrentDownloads} tasks'),
                    trailing: DropdownButton<int>(
                      value: settings.maxConcurrentDownloads,
                      underline: const SizedBox.shrink(),
                      items: [1, 2, 3, 4, 5]
                          .map((n) => DropdownMenuItem(
                                value: n,
                                child: Text('$n'),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) notifier.setMaxConcurrentDownloads(v);
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.wifi_rounded),
                    title: const Text('Wi-Fi Only'),
                    subtitle: const Text('Pause downloads on mobile data'),
                    value: settings.wifiOnly,
                    onChanged: notifier.setWifiOnly,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.notifications_outlined),
                    title: const Text('Download Notifications'),
                    subtitle: const Text('Show progress and completion alerts'),
                    value: settings.notificationsEnabled,
                    onChanged: (v) async {
                      await notifier.setNotificationsEnabled(v);
                      if (v) {
                        await ref
                            .read(notificationServiceProvider)
                            .requestPermission();
                      }
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(Icons.cleaning_services_outlined),
                    title: const Text('Auto Cleanup'),
                    subtitle: const Text('Remove stale failed temporary files'),
                    value: settings.autoCleanupFailed,
                    onChanged: notifier.setAutoCleanupFailed,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _SectionHeader('Integrations'),
            Card(
              child: ListTile(
                leading: const Icon(Icons.key_rounded, color: AppColors.youtube),
                title: const Text('YouTube Data API Key'),
                subtitle: Text(
                  _hasApiKey
                      ? 'Configured securely in encrypted storage'
                      : 'Not configured (required for YouTube playlists)',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _configureYouTubeApiKey,
              ),
            ),
            const SizedBox(height: 18),
            _SectionHeader('Storage & History'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.sd_storage_outlined),
                    title: const Text('Storage Management'),
                    subtitle: Text(
                      '$mediaCount media files • ${Formatters.formatBytes(totalBytes)}',
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.history_rounded),
                    title: const Text('Clear Download History'),
                    subtitle: const Text(
                      'Removes completed, failed & cancelled records',
                    ),
                    onTap: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      await ref.read(databaseProvider).clearDownloadHistory();
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Download history cleared.'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _SectionHeader('About & Privacy'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text('Privacy & Compliance'),
                    subtitle: const Text(
                      'No DRM bypass, no scraping, encrypted API key storage',
                    ),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Privacy & Compliance'),
                        content: const Text(
                          'MediaFlow respects platform Terms of Service and user privacy.\n\n'
                          '• Clipboard is only read when you tap Paste.\n'
                          '• API keys are stored using Android EncryptedSharedPreferences.\n'
                          '• Downloads only support authorized direct media URLs.\n'
                          '• YouTube playlists use the official YouTube Data API v3 for metadata only.',
                        ),
                        actions: [
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  const ListTile(
                    leading: Icon(Icons.info_outline_rounded),
                    title: Text('About MediaFlow'),
                    subtitle: Text('Version 1.0.0 • All-in-One Media Manager'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'System default';
    }
  }

  Future<void> _pickTheme(ThemeMode current, AppSettingsNotifier notifier) async {
    final chosen = await showDialog<ThemeMode>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Choose Theme'),
        children: ThemeMode.values
            .map(
              (m) => RadioListTile<ThemeMode>(
                value: m,
                groupValue: current,
                title: Text(_themeLabel(m)),
                onChanged: (v) => Navigator.pop(ctx, v),
              ),
            )
            .toList(),
      ),
    );
    if (chosen != null) await notifier.setThemeMode(chosen);
  }

  Future<void> _configureYouTubeApiKey() async {
    final storage = ref.read(secureStorageProvider);
    final existing = await storage.getYouTubeApiKey();
    if (!mounted) return;
    final ctrl = TextEditingController(text: existing ?? '');
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('YouTube Data API v3 Key'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Stored securely on your device using encrypted storage. Never hardcoded or sent anywhere except googleapis.com.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'API Key',
                hintText: 'AIza...',
              ),
            ),
          ],
        ),
        actions: [
          if (_hasApiKey)
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'clear'),
              child: const Text('Remove'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'save'),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (action == 'save') {
      await storage.saveYouTubeApiKey(ctrl.text);
      await _checkApiKey();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('YouTube API key saved securely.')),
        );
      }
    } else if (action == 'clear') {
      await storage.clearYouTubeApiKey();
      await _checkApiKey();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('YouTube API key removed.')),
        );
      }
    }
    ctrl.dispose();
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
      ),
    );
  }
}
