import 'dart:async';
import 'dart:io' show Directory, File, FileMode, FileSystemException, HttpException, Platform, RandomAccessFile;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/services/notification_service.dart';
import '../core/services/settings_service.dart';
import '../core/utils/formatters.dart';
import '../core/utils/url_security.dart';
import '../data/database/app_database.dart' hide Platform;
import '../domain/models/download_task_status.dart';

class DownloadEnqueueResult {
  final bool started;
  final bool isDuplicate;
  final String? taskId;
  final String message;

  const DownloadEnqueueResult({
    required this.started,
    required this.message,
    this.isDuplicate = false,
    this.taskId,
  });
}

class DownloadEngine {
  final AppDatabase _db;
  final NotificationService _notifications;
  final AppSettingsState Function() _getSettings;
  final Dio _dio;
  final _uuid = const Uuid();

  final Map<String, CancelToken> _activeTokens = {};
  final List<String> _queue = [];
  bool _isProcessingQueue = false;

  DownloadEngine({
    required AppDatabase db,
    required NotificationService notifications,
    required AppSettingsState Function() getSettings,
    Dio? dio,
  })  : _db = db,
        _notifications = notifications,
        _getSettings = getSettings,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(minutes: 10),
                followRedirects: true,
                maxRedirects: 5,
              ),
            );

  /// Restores interrupted downloads after app restart so users can resume or retry.
  Future<void> restoreTasksOnStartup() async {
    final all = await _db.getAllDownloads();
    for (final task in all) {
      if (task.status == 'DOWNLOADING' || task.status == 'VALIDATING') {
        await _db.updateDownloadProgress(
          id: task.id,
          status: task.supportsResume ? 'PAUSED' : 'FAILED',
          progress: task.progress,
          downloadedBytes: task.downloadedBytes,
          totalBytes: task.totalBytes,
          speedBytesPerSec: 0,
          errorMessage: task.supportsResume
              ? 'Paused after app restart. Tap Resume to continue.'
              : 'Interrupted by app restart. Tap Retry to download again.',
        );
      } else if (task.status == 'PENDING' || task.status == 'READY') {
        if (!_queue.contains(task.id)) {
          _queue.add(task.id);
        }
      }
    }
    _pumpQueue();
  }

  Future<Directory> getDownloadDirectory() async {
    final custom = _getSettings().customDownloadPath;
    if (custom != null && custom.trim().isNotEmpty) {
      final dir = Directory(custom);
      if (await dir.exists()) return dir;
      try {
        return await dir.create(recursive: true);
      } catch (_) {
        // Fallback to app directory if scoped storage denies custom path.
      }
    }
    Directory base;
    if (Platform.isAndroid) {
      base = (await getExternalStorageDirectory()) ??
          await getApplicationDocumentsDirectory();
    } else {
      base = await getApplicationDocumentsDirectory();
    }
    final mediaDir = Directory(p.join(base.path, 'MediaFlow'));
    if (!await mediaDir.exists()) {
      await mediaDir.create(recursive: true);
    }
    return mediaDir;
  }

  Future<DownloadEnqueueResult> enqueue({
    required String url,
    required String title,
    String platformName = 'Direct Media',
    String? mimeType,
    int? expectedBytes,
    bool allowDuplicate = false,
  }) async {
    final validation = UrlSecurity.validate(url);
    if (!validation.isValid) {
      return DownloadEnqueueResult(
        started: false,
        message: validation.errorMessage ?? 'Invalid URL.',
      );
    }

    if (!allowDuplicate) {
      final existing = await _db.getDownloadByUrl(url);
      if (existing != null && existing.status != 'CANCELLED') {
        return DownloadEnqueueResult(
          started: false,
          isDuplicate: true,
          taskId: existing.id,
          message: 'This URL is already in your downloads (${existing.status.toLowerCase()}).',
        );
      }
    }

    final id = _uuid.v4();
    final safeTitle = UrlSecurity.sanitizeFileName(title, fallback: 'media_$id');
    final downloadDir = await getDownloadDirectory();
    final targetPath = p.join(downloadDir.path, safeTitle);

    await _db.upsertDownload(
      DownloadsCompanion.insert(
        id: id,
        url: url,
        title: safeTitle,
        status: const Value('PENDING'),
        progress: const Value(0.0),
        totalBytes: Value(expectedBytes ?? 0),
        downloadedBytes: const Value(0),
        filePath: Value(targetPath),
        mimeType: Value(mimeType ?? lookupMimeType(safeTitle) ?? 'application/octet-stream'),
        platformName: Value(platformName),
        supportsResume: const Value(false),
        speedBytesPerSec: const Value(0),
      ),
    );

    _queue.add(id);
    _pumpQueue();

    return DownloadEnqueueResult(
      started: true,
      taskId: id,
      message: 'Added "$safeTitle" to download queue.',
    );
  }

  void _pumpQueue() {
    if (_isProcessingQueue) return;
    _isProcessingQueue = true;

    final maxConcurrent = _getSettings().maxConcurrentDownloads.clamp(1, 5);
    while (_activeTokens.length < maxConcurrent && _queue.isNotEmpty) {
      final nextId = _queue.removeAt(0);
      unawaited(_runTask(nextId));
    }

    _isProcessingQueue = false;
  }

  Future<bool> _hasAllowedNetwork() async {
    final results = await Connectivity().checkConnectivity();
    if (results.contains(ConnectivityResult.none)) {
      return false;
    }
    if (_getSettings().wifiOnly) {
      return results.contains(ConnectivityResult.wifi) ||
          results.contains(ConnectivityResult.ethernet);
    }
    return true;
  }

  Future<void> _runTask(String taskId) async {
    final all = await _db.getAllDownloads();
    final task = all.where((t) => t.id == taskId).firstOrNull;
    if (task == null) return;

    final cancelToken = CancelToken();
    _activeTokens[taskId] = cancelToken;

    RandomAccessFile? raf;
    final settings = _getSettings();

    try {
      await _db.updateDownloadProgress(
        id: taskId,
        status: DownloadTaskStatus.validating.dbValue,
        progress: task.progress,
        downloadedBytes: task.downloadedBytes,
        totalBytes: task.totalBytes,
        speedBytesPerSec: 0,
        errorMessage: null,
      );

      final allowedNet = await _hasAllowedNetwork();
      if (!allowedNet) {
        final msg = settings.wifiOnly
            ? 'Waiting for Wi-Fi connection (Wi-Fi only is enabled).'
            : 'No internet connection.';
        await _db.updateDownloadProgress(
          id: taskId,
          status: DownloadTaskStatus.paused.dbValue,
          progress: task.progress,
          downloadedBytes: task.downloadedBytes,
          totalBytes: task.totalBytes,
          speedBytesPerSec: 0,
          errorMessage: msg,
        );
        return;
      }

      // Determine file path and check existing partial bytes
      final dir = await getDownloadDirectory();
      final targetPath = task.filePath ?? p.join(dir.path, UrlSecurity.sanitizeFileName(task.title));
      if (!UrlSecurity.isPathInsideDirectory(targetPath, dir.path) &&
          settings.customDownloadPath == null) {
        throw const FileSystemException('Invalid download destination path.');
      }

      final partFile = File('$targetPath.part');
      int existingBytes = 0;
      if (await partFile.exists()) {
        existingBytes = await partFile.length();
      }

      // Probe server for content-length & range support
      bool supportsResume = false;
      int totalBytes = task.totalBytes;
      String? resolvedMime = task.mimeType;

      try {
        final head = await _dio.head<void>(
          task.url,
          cancelToken: cancelToken,
          options: Options(validateStatus: (s) => s != null && s < 500),
        );
        if ((head.statusCode ?? 0) >= 200 && (head.statusCode ?? 0) < 400) {
          final acceptRanges = head.headers.value('accept-ranges')?.toLowerCase();
          supportsResume = acceptRanges == 'bytes';
          final cl = head.headers.value('content-length');
          if (cl != null) {
            totalBytes = int.tryParse(cl) ?? totalBytes;
          }
          final ct = head.headers.value('content-type');
          if (ct != null && ct.trim().isNotEmpty) {
            resolvedMime = ct.split(';').first.trim();
          }
        }
      } catch (_) {
        // Proceed with GET even if HEAD is rejected by server.
      }

      if (!supportsResume && existingBytes > 0) {
        existingBytes = 0;
        if (await partFile.exists()) {
          await partFile.delete();
        }
      }

      final headers = <String, dynamic>{};
      if (supportsResume && existingBytes > 0) {
        headers['Range'] = 'bytes=$existingBytes-';
      }

      await _db.updateDownloadProgress(
        id: taskId,
        status: DownloadTaskStatus.downloading.dbValue,
        progress: totalBytes > 0 ? existingBytes / totalBytes : 0.0,
        downloadedBytes: existingBytes,
        totalBytes: totalBytes,
        speedBytesPerSec: 0,
        supportsResume: supportsResume,
      );

      final response = await _dio.get<ResponseBody>(
        task.url,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          headers: headers,
          validateStatus: (s) => s != null && s >= 200 && s < 400,
        ),
      );

      final statusCode = response.statusCode ?? 200;
      if (statusCode == 200 && existingBytes > 0) {
        // Server ignored Range header; start fresh.
        existingBytes = 0;
      }

      final contentLengthHeader = response.headers.value('content-length');
      final responseLen = contentLengthHeader != null
          ? int.tryParse(contentLengthHeader) ?? 0
          : 0;
      if (statusCode == 206 && responseLen > 0) {
        totalBytes = existingBytes + responseLen;
      } else if (responseLen > 0) {
        totalBytes = responseLen;
      }

      final stream = response.data?.stream;
      if (stream == null) {
        throw const HttpException('Empty response stream from server.');
      }

      await partFile.parent.create(recursive: true);
      raf = await partFile.open(
        mode: existingBytes > 0 ? FileMode.append : FileMode.write,
      );

      int downloaded = existingBytes;
      int lastReportedBytes = downloaded;
      DateTime lastReportTime = DateTime.now();

      await for (final chunk in stream) {
        if (cancelToken.isCancelled) {
          throw DioException.requestCancelled(
            requestOptions: response.requestOptions,
            reason: 'cancelled',
          );
        }
        await raf.writeFrom(chunk);
        downloaded += chunk.length;

        final now = DateTime.now();
        final elapsedMs = now.difference(lastReportTime).inMilliseconds;
        if (elapsedMs >= 350) {
          final bytesDelta = downloaded - lastReportedBytes;
          final speed = elapsedMs > 0
              ? (bytesDelta * 1000 / elapsedMs).round()
              : 0;
          final progress = totalBytes > 0
              ? (downloaded / totalBytes).clamp(0.0, 1.0)
              : 0.0;
          final pct = (progress * 100).round();

          await _db.updateDownloadProgress(
            id: taskId,
            status: DownloadTaskStatus.downloading.dbValue,
            progress: progress,
            downloadedBytes: downloaded,
            totalBytes: totalBytes,
            speedBytesPerSec: speed,
            supportsResume: supportsResume,
          );

          final etaSeconds = (speed > 0 && totalBytes > downloaded)
              ? ((totalBytes - downloaded) / speed).round()
              : 0;
          final subtitle = totalBytes > 0
              ? '$pct% • ${Formatters.formatSpeed(speed.toDouble())} • ETA ${Formatters.formatEta(etaSeconds)}'
              : '${Formatters.formatBytes(downloaded)} • ${Formatters.formatSpeed(speed.toDouble())}';

          await _notifications.showProgress(
            taskId: taskId,
            title: task.title,
            progressPercent: pct,
            body: subtitle,
            enabled: _getSettings().notificationsEnabled,
          );

          lastReportedBytes = downloaded;
          lastReportTime = now;
        }
      }

      await raf.flush();
      await raf.close();
      raf = null;

      final finalFile = File(targetPath);
      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await partFile.rename(targetPath);

      final actualSize = await finalFile.length();
      await _db.updateDownloadProgress(
        id: taskId,
        status: DownloadTaskStatus.completed.dbValue,
        progress: 1.0,
        downloadedBytes: actualSize,
        totalBytes: actualSize,
        speedBytesPerSec: 0,
        supportsResume: supportsResume,
      );

      await _db.recordDownloadHistory(
        id: _uuid.v4(),
        taskId: taskId,
        status: DownloadTaskStatus.completed.dbValue,
      );

      // Register in local media library
      await _db.upsertMediaFile(
        MediaFilesCompanion.insert(
          id: _uuid.v4(),
          title: task.title,
          path: targetPath,
          mimeType: Value(resolvedMime ?? lookupMimeType(targetPath) ?? 'video/mp4'),
          fileSize: Value(actualSize),
          duration: const Value(0),
        ),
      );

      await _notifications.showCompleted(
        taskId: taskId,
        title: task.title,
        enabled: _getSettings().notificationsEnabled,
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        final reason = e.error?.toString() ?? '';
        final current = (await _db.getAllDownloads())
            .where((t) => t.id == taskId)
            .firstOrNull;
        final isPaused = reason == 'paused';
        await _db.updateDownloadProgress(
          id: taskId,
          status: isPaused
              ? DownloadTaskStatus.paused.dbValue
              : DownloadTaskStatus.cancelled.dbValue,
          progress: current?.progress ?? task.progress,
          downloadedBytes: current?.downloadedBytes ?? task.downloadedBytes,
          totalBytes: current?.totalBytes ?? task.totalBytes,
          speedBytesPerSec: 0,
          errorMessage: isPaused ? null : 'Download cancelled.',
        );
        await _notifications.cancel(taskId);
      } else {
        final friendly = _friendlyDioError(e);
        final current = (await _db.getAllDownloads())
            .where((t) => t.id == taskId)
            .firstOrNull;
        await _db.updateDownloadProgress(
          id: taskId,
          status: DownloadTaskStatus.failed.dbValue,
          progress: current?.progress ?? task.progress,
          downloadedBytes: current?.downloadedBytes ?? task.downloadedBytes,
          totalBytes: current?.totalBytes ?? task.totalBytes,
          speedBytesPerSec: 0,
          errorMessage: friendly,
        );
        await _db.recordDownloadHistory(
          id: _uuid.v4(),
          taskId: taskId,
          status: DownloadTaskStatus.failed.dbValue,
        );
        await _notifications.showFailed(
          taskId: taskId,
          title: task.title,
          reason: friendly,
          enabled: _getSettings().notificationsEnabled,
        );
      }
    } on FileSystemException catch (e) {
      await _db.updateDownloadProgress(
        id: taskId,
        status: DownloadTaskStatus.failed.dbValue,
        progress: task.progress,
        downloadedBytes: task.downloadedBytes,
        totalBytes: task.totalBytes,
        speedBytesPerSec: 0,
        errorMessage: 'Storage error: ${e.message}',
      );
      await _notifications.showFailed(
        taskId: taskId,
        title: task.title,
        reason: 'Storage error or insufficient space.',
        enabled: _getSettings().notificationsEnabled,
      );
    } catch (e) {
      await _db.updateDownloadProgress(
        id: taskId,
        status: DownloadTaskStatus.failed.dbValue,
        progress: task.progress,
        downloadedBytes: task.downloadedBytes,
        totalBytes: task.totalBytes,
        speedBytesPerSec: 0,
        errorMessage: e.toString(),
      );
      await _notifications.showFailed(
        taskId: taskId,
        title: task.title,
        reason: e.toString(),
        enabled: _getSettings().notificationsEnabled,
      );
    } finally {
      if (raf != null) {
        try {
          await raf.close();
        } catch (_) {}
      }
      _activeTokens.remove(taskId);
      _pumpQueue();
    }
  }

  String _friendlyDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Connection timed out. Please check your internet and retry.';
      case DioExceptionType.connectionError:
        return 'Network disconnected or host unreachable.';
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode;
        return 'Server returned HTTP $code.';
      case DioExceptionType.badCertificate:
        return 'HTTPS certificate verification failed.';
      default:
        return e.message ?? 'Download failed.';
    }
  }

  Future<void> pause(String taskId) async {
    _queue.remove(taskId);
    final token = _activeTokens[taskId];
    if (token != null && !token.isCancelled) {
      token.cancel('paused');
    } else {
      final task = (await _db.getAllDownloads())
          .where((t) => t.id == taskId)
          .firstOrNull;
      if (task != null) {
        await _db.updateDownloadProgress(
          id: taskId,
          status: DownloadTaskStatus.paused.dbValue,
          progress: task.progress,
          downloadedBytes: task.downloadedBytes,
          totalBytes: task.totalBytes,
          speedBytesPerSec: 0,
        );
      }
    }
    await _notifications.cancel(taskId);
  }

  Future<void> resume(String taskId) async {
    if (_activeTokens.containsKey(taskId)) return;
    final task = (await _db.getAllDownloads())
        .where((t) => t.id == taskId)
        .firstOrNull;
    if (task == null) return;
    await _db.updateDownloadProgress(
      id: taskId,
      status: DownloadTaskStatus.pending.dbValue,
      progress: task.progress,
      downloadedBytes: task.downloadedBytes,
      totalBytes: task.totalBytes,
      speedBytesPerSec: 0,
      errorMessage: null,
    );
    if (!_queue.contains(taskId)) {
      _queue.add(taskId);
    }
    _pumpQueue();
  }

  Future<void> retry(String taskId) => resume(taskId);

  Future<void> cancel(String taskId) async {
    _queue.remove(taskId);
    final token = _activeTokens[taskId];
    if (token != null && !token.isCancelled) {
      token.cancel('cancelled');
    } else {
      final task = (await _db.getAllDownloads())
          .where((t) => t.id == taskId)
          .firstOrNull;
      if (task != null) {
        await _db.updateDownloadProgress(
          id: taskId,
          status: DownloadTaskStatus.cancelled.dbValue,
          progress: task.progress,
          downloadedBytes: task.downloadedBytes,
          totalBytes: task.totalBytes,
          speedBytesPerSec: 0,
          errorMessage: 'Cancelled by user.',
        );
      }
    }
    await _notifications.cancel(taskId);
  }

  Future<void> removeTask(String taskId, {bool deleteFile = false}) async {
    await cancel(taskId);
    final task = (await _db.getAllDownloads())
        .where((t) => t.id == taskId)
        .firstOrNull;
    if (task != null && task.filePath != null) {
      final part = File('${task.filePath!}.part');
      if (await part.exists()) {
        try {
          await part.delete();
        } catch (_) {}
      }
      if (deleteFile) {
        final f = File(task.filePath!);
        if (await f.exists()) {
          try {
            await f.delete();
          } catch (_) {}
        }
      }
    }
    await _db.deleteDownload(taskId);
  }

  void dispose() {
    for (final token in _activeTokens.values) {
      if (!token.isCancelled) token.cancel('disposed');
    }
    _activeTokens.clear();
  }
}
