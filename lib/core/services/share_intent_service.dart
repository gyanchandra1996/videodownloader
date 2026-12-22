import 'dart:async';

import 'package:flutter/services.dart';
import '../utils/url_security.dart';

/// Bridges Android ACTION_SEND share intents from MainActivity.kt.
/// Includes duplicate intent protection so rotating or rebuilding never
/// re-triggers the same shared URL.
class ShareIntentService {
  static const _methodChannel = MethodChannel('com.mediaflow.app/share');
  static const _eventChannel = EventChannel('com.mediaflow.app/share_events');

  String? _lastHandledSignature;
  DateTime? _lastHandledAt;

  Stream<String>? _sharedUrlStream;

  Future<String?> consumeInitialSharedUrl() async {
    try {
      final raw = await _methodChannel.invokeMethod<String>('getInitialSharedText');
      return _processRaw(raw);
    } catch (_) {
      return null;
    }
  }

  Stream<String> get sharedUrlStream {
    _sharedUrlStream ??= _eventChannel
        .receiveBroadcastStream()
        .map((event) => _processRaw(event?.toString()))
        .where((url) => url != null)
        .cast<String>();
    return _sharedUrlStream!;
  }

  String? _processRaw(String? raw) {
    final extracted = UrlSecurity.extractUrl(raw);
    if (extracted == null) return null;

    final now = DateTime.now();
    if (_lastHandledSignature == extracted &&
        _lastHandledAt != null &&
        now.difference(_lastHandledAt!).inSeconds < 3) {
      return null; // Duplicate intent protection
    }
    _lastHandledSignature = extracted;
    _lastHandledAt = now;
    return extracted;
  }
}
