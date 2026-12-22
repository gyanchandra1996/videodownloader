import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_colors.dart';

class AppSettingsState {
  final ThemeMode themeMode;
  final int accentColorValue;
  final int maxConcurrentDownloads;
  final bool wifiOnly;
  final bool notificationsEnabled;
  final bool autoCleanupFailed;
  final String? customDownloadPath;
  final String defaultDownloadBehavior; // 'ask' | 'auto'

  const AppSettingsState({
    this.themeMode = ThemeMode.dark,
    this.accentColorValue = 0xFF3B82F6,
    this.maxConcurrentDownloads = 2,
    this.wifiOnly = false,
    this.notificationsEnabled = true,
    this.autoCleanupFailed = false,
    this.customDownloadPath,
    this.defaultDownloadBehavior = 'ask',
  });

  Color get accentColor => Color(accentColorValue);

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    int? accentColorValue,
    int? maxConcurrentDownloads,
    bool? wifiOnly,
    bool? notificationsEnabled,
    bool? autoCleanupFailed,
    String? customDownloadPath,
    bool clearCustomPath = false,
    String? defaultDownloadBehavior,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      accentColorValue: accentColorValue ?? this.accentColorValue,
      maxConcurrentDownloads:
          maxConcurrentDownloads ?? this.maxConcurrentDownloads,
      wifiOnly: wifiOnly ?? this.wifiOnly,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      autoCleanupFailed: autoCleanupFailed ?? this.autoCleanupFailed,
      customDownloadPath:
          clearCustomPath ? null : (customDownloadPath ?? this.customDownloadPath),
      defaultDownloadBehavior:
          defaultDownloadBehavior ?? this.defaultDownloadBehavior,
    );
  }
}

class AppSettingsNotifier extends StateNotifier<AppSettingsState> {
  final SharedPreferences _prefs;

  AppSettingsNotifier(this._prefs) : super(_load(_prefs));

  static const _kThemeMode = 'theme_mode';
  static const _kAccent = 'accent_color';
  static const _kMaxConcurrent = 'max_concurrent_downloads';
  static const _kWifiOnly = 'wifi_only';
  static const _kNotifications = 'notifications_enabled';
  static const _kAutoCleanup = 'auto_cleanup_failed';
  static const _kDownloadPath = 'custom_download_path';
  static const _kBehavior = 'default_download_behavior';

  static AppSettingsState _load(SharedPreferences prefs) {
    final themeIndex = prefs.getInt(_kThemeMode) ?? ThemeMode.dark.index;
    final themeMode = ThemeMode.values[
        themeIndex.clamp(0, ThemeMode.values.length - 1)];
    return AppSettingsState(
      themeMode: themeMode,
      accentColorValue: prefs.getInt(_kAccent) ?? colorToArgb(AppColors.electricBlue),
      maxConcurrentDownloads: (prefs.getInt(_kMaxConcurrent) ?? 2).clamp(1, 5),
      wifiOnly: prefs.getBool(_kWifiOnly) ?? false,
      notificationsEnabled: prefs.getBool(_kNotifications) ?? true,
      autoCleanupFailed: prefs.getBool(_kAutoCleanup) ?? false,
      customDownloadPath: prefs.getString(_kDownloadPath),
      defaultDownloadBehavior: prefs.getString(_kBehavior) ?? 'ask',
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _prefs.setInt(_kThemeMode, mode.index);
  }

  static int colorToArgb(Color color) {
    final a = (color.a * 255.0).round() & 0xff;
    final r = (color.r * 255.0).round() & 0xff;
    final g = (color.g * 255.0).round() & 0xff;
    final b = (color.b * 255.0).round() & 0xff;
    return (a << 24) | (r << 16) | (g << 8) | b;
  }

  Future<void> setAccentColor(Color color) async {
    final value = colorToArgb(color);
    state = state.copyWith(accentColorValue: value);
    await _prefs.setInt(_kAccent, value);
  }

  Future<void> setMaxConcurrentDownloads(int count) async {
    final clamped = count.clamp(1, 5);
    state = state.copyWith(maxConcurrentDownloads: clamped);
    await _prefs.setInt(_kMaxConcurrent, clamped);
  }

  Future<void> setWifiOnly(bool value) async {
    state = state.copyWith(wifiOnly: value);
    await _prefs.setBool(_kWifiOnly, value);
  }

  Future<void> setNotificationsEnabled(bool value) async {
    state = state.copyWith(notificationsEnabled: value);
    await _prefs.setBool(_kNotifications, value);
  }

  Future<void> setAutoCleanupFailed(bool value) async {
    state = state.copyWith(autoCleanupFailed: value);
    await _prefs.setBool(_kAutoCleanup, value);
  }

  Future<void> setCustomDownloadPath(String? path) async {
    if (path == null || path.isEmpty) {
      state = state.copyWith(clearCustomPath: true);
      await _prefs.remove(_kDownloadPath);
    } else {
      state = state.copyWith(customDownloadPath: path);
      await _prefs.setString(_kDownloadPath, path);
    }
  }

  Future<void> setDefaultDownloadBehavior(String value) async {
    state = state.copyWith(defaultDownloadBehavior: value);
    await _prefs.setString(_kBehavior, value);
  }
}

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Must be overridden in main()');
});

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettingsState>((ref) {
  return AppSettingsNotifier(ref.watch(sharedPreferencesProvider));
});
