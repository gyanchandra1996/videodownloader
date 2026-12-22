# MediaFlow – All-in-One Media Manager

A Flutter Android media management application built with **Material 3**, **Riverpod**, **GoRouter**, **Dio**, **Drift (SQLite)**, **Flutter Secure Storage**, **Video Player**, **just_audio**, **WebView**, and native **Kotlin** Android `ACTION_SEND` share intent support.

## Compliance Notice

MediaFlow is designed strictly around platform API terms and content rights:
- Never bypasses DRM or authentication.
- Never scrapes restricted platform content or uses unauthorized third-party downloader APIs.
- YouTube playlists use the **official YouTube Data API v3** for metadata browsing and official playback.
- Direct downloads are enabled only for authorized direct media URLs (e.g., MP4, MP3, WebM, M4A, etc.).
- Clipboard is never read automatically without user action (tapping **Paste URL**).

## Key Features

- **5-Tab Navigation (`StatefulShellRoute`)**: Home, Downloads, Playlists, Library, Settings + pushed In-App Browser, Video Player, Audio Player, and Playlist Detail screens.
- **Smart URL Analyzer & 8 Platform Adapters**: `YouTubeAdapter`, `InstagramAdapter`, `FacebookAdapter`, `TwitterAdapter`, `VimeoAdapter`, `GoogleDriveAdapter`, `TelegramAdapter`, and `DirectUrlAdapter`, returning standardized `PlatformResult` objects with safe URL scheme validation and shortened-URL warnings.
- **Streaming Download Manager**: Dio streaming engine writing directly to disk, HTTP `Range` resume support where offered by the server, configurable concurrent queue, Wi-Fi only mode, duplicate detection, speed/ETA tracking, local notifications, and startup recovery of interrupted tasks.
- **Drift SQLite Database**: 8 tables (`downloads`, `media_files`, `playlists`, `playlist_items`, `platforms`, `download_history`, `favorites`, `settings`) with foreign keys, indexes, migrations, and transactions.
- **My Library**: Categories (All Media, Videos, Audio, Favorites, Recently Added, Large Files), Grid/List views, search, sort, import local media via `FilePicker`, rename, delete (optional disk removal), share, and favorite.
- **Built-in Video & Audio Players**: Fullscreen landscape mode, seek, ±10s, playback speed, mute/volume, and automatic playback position resume.
- **YouTube Playlist Manager**: Official YouTube Data API v3 integration with pagination, search, Select All/Deselect All, refresh, local saving, and Open in YouTube.
- **Android Share Intent**: Native Kotlin `MethodChannel`/`EventChannel` in `MainActivity.kt` handling cold-start and warm-start `ACTION_SEND` (`text/plain`) intents with duplicate intent protection.
- **In-App Browser**: Address bar, search, back/forward/reload/home, copy/share/open external, and one-tap URL analysis.
- **Settings**: Light/Dark/System theme, accent color presets, download location, max concurrent downloads, Wi-Fi only, notifications, auto cleanup, storage management, clear history, and encrypted YouTube API key setup.

## YouTube Data API v3 Setup

1. Go to the [Google Cloud Console](https://console.cloud.google.com/).
2. Create or select a project and enable **YouTube Data API v3**.
3. Create an **API Key** under *APIs & Services → Credentials*.
4. In MediaFlow, open **Settings → YouTube Data API Key** and paste your key. It is stored securely on-device via `FlutterSecureStorage` (`EncryptedSharedPreferences`) and is never hardcoded in source code.

## Verification & Build Commands

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter build apk --release
```

The release APK will be generated at:
`build/app/outputs/flutter-apk/app-release.apk`

> **Release Signing Note:** `android/app/build.gradle` currently uses debug signing for local testing APKs. Replace `signingConfigs.debug` with your production release keystore before publishing.

> **Gradle Network Note:** If `flutter build apk --release` fails with `java.net.ConnectException: Connection timed out` while downloading Gradle, ensure your network/firewall allows access to `services.gradle.org` or configure a local Gradle distribution in `android/gradle/wrapper/gradle-wrapper.properties`.
