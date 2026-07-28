import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/runtime_config.dart';

enum LogLevel { debug, info, warn, error }

/// Optional remote diagnostics for developer-operated builds.
///
/// The logger is a no-op unless all Better Stack values are supplied at build
/// time and `REMOTE_LOGGING_ENABLED` is true. Callers must use stable event
/// names and metadata rather than user content. [TelemetrySanitizer] provides a
/// second line of defence for accidentally supplied sensitive fields.
abstract final class BetterStackLogger {
  static bool get isEnabled => RuntimeConfig.isRemoteLoggingConfigured;

  static Future<void> log(
    String event, {
    LogLevel level = LogLevel.debug,
    Map<String, Object?>? data,
  }) async {
    if (!isEnabled) return;

    final payload = <String, Object?>{
      'dt': DateTime.now().toUtc().toIso8601String(),
      'event': event,
      'level': level.name,
      'platform': 'flutter',
      if (data != null && data.isNotEmpty)
        'data': TelemetrySanitizer.sanitize(data),
    };

    try {
      await http.post(
        Uri.parse(RuntimeConfig.betterStackIngestionHost),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${RuntimeConfig.betterStackSourceToken}',
        },
        body: jsonEncode(payload),
      );
    } catch (_) {
      // Diagnostics must never affect the user-facing application.
    }
  }

  static Future<void> debug(String event, {Map<String, Object?>? data}) =>
      log(event, data: data);

  static Future<void> info(String event, {Map<String, Object?>? data}) =>
      log(event, level: LogLevel.info, data: data);

  static Future<void> warn(String event, {Map<String, Object?>? data}) =>
      log(event, level: LogLevel.warn, data: data);

  static Future<void> error(String event, {Map<String, Object?>? data}) =>
      log(event, level: LogLevel.error, data: data);
}

/// Redacts metadata fields that could contain credentials or user content.
///
/// Numeric aggregates such as token counts, durations, status codes, and item
/// counts remain available because they are useful for live debugging without
/// revealing the underlying recording or transcription.
abstract final class TelemetrySanitizer {
  static const String redacted = '<redacted>';

  static const List<String> _sensitiveKeyFragments = [
    'apikey',
    'authorization',
    'secret',
    'password',
    'credential',
    'bottoken',
    'sourcetoken',
    'tokenprefix',
    'chatid',
    'sessionid',
    'blockid',
    'transcription',
    'prompt',
    'content',
    'preview',
    'body',
    'payload',
    'response',
    'filepath',
    'filename',
    'path',
    'url',
    'endpoint',
    'message',
    'exception',
    'error',
  ];

  static Map<String, Object?> sanitize(Map<String, Object?> data) {
    return data.map((key, value) {
      if (_isSensitiveKey(key)) {
        return MapEntry(key, redacted);
      }
      return MapEntry(key, _sanitizeValue(value));
    });
  }

  static bool _isSensitiveKey(String key) {
    final normalized = key.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
    return _sensitiveKeyFragments.any(normalized.contains);
  }

  static Object? _sanitizeValue(Object? value) {
    return switch (value) {
      Map<String, Object?> map => sanitize(map),
      List<Object?> list => list.map(_sanitizeValue).toList(),
      String() || num() || bool() || null => value,
      _ => value.toString(),
    };
  }
}
