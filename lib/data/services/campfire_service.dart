import 'package:dio/dio.dart';
import '../../core/logging/betterstack_logger.dart';

/// Service for sending a transcription to the user's own Campfire Notes Inbox
/// server, which hands it to the Campfire Notes VS Code extension.
///
/// The send URL (`https://…/v1/mailboxes/<id>/notes`) is the only credential:
/// it can add notes, never read them. Errors are logged but never thrown;
/// callers receive a [bool] result. The URL is a secret and is never logged.
///
/// API contract: Campfire Notes `docs/inbox-protocol.md`.
class CampfireService {
  static final RegExp _sendUrlPattern = RegExp(
    r'^https://[^/\s]+/v1/mailboxes/[0-9a-f]{32}/notes$',
  );

  /// Limits enforced by the server; a title over them is rejected outright.
  static const int _maxTitleLength = 200;

  /// Whether [url] looks like the send URL shown by Campfire Notes.
  static bool isSendUrl(String url) => _sendUrlPattern.hasMatch(url.trim());

  /// JSON body of `POST <sendUrl>`.
  ///
  /// [idempotencyKey] makes a retry of the same transcription a no-op while the
  /// first copy is still waiting on the server.
  static Map<String, dynamic> buildPayload({
    required String transcription,
    String? title,
    int? wordCount,
    DateTime? recordedAt,
    String? idempotencyKey,
  }) {
    var cleanTitle = title?.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
    if (cleanTitle.length > _maxTitleLength) {
      cleanTitle = cleanTitle.substring(0, _maxTitleLength).trim();
    }
    return {
      'body': transcription,
      if (cleanTitle.isNotEmpty) 'title': cleanTitle,
      if (recordedAt != null) 'createdAt': recordedAt.toUtc().toIso8601String(),
      'metadata': {
        'source': 'hiragana',
        if (wordCount != null) 'wordCount': '$wordCount',
      },
      if (idempotencyKey != null) 'idempotencyKey': idempotencyKey,
    };
  }

  /// Send a transcription as a new note.
  ///
  /// Returns [true] only if the server accepted it (HTTP 200 or 201).
  static Future<bool> sendNote({
    required String sendUrl,
    required String transcription,
    String? title,
    int? wordCount,
    DateTime? recordedAt,
    String? idempotencyKey,
  }) async {
    final url = sendUrl.trim();
    if (!isSendUrl(url)) {
      BetterStackLogger.warn('CampfireService: send URL not configured');
      return false;
    }

    final payload = buildPayload(
      transcription: transcription,
      title: title,
      wordCount: wordCount,
      recordedAt: recordedAt,
      idempotencyKey: idempotencyKey,
    );
    BetterStackLogger.debug(
      'CampfireService: POST note',
      data: {'textLength': transcription.length},
    );

    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          headers: {'Content-Type': 'application/json'},
        ),
      );
      final response = await dio.post<dynamic>(url, data: payload);
      final status = response.statusCode;
      if (status == 200 || status == 201) {
        BetterStackLogger.info('CampfireService: note delivered OK');
        return true;
      }
      BetterStackLogger.warn(
        'CampfireService: unexpected status',
        data: {'status': status},
      );
      return false;
    } on DioException catch (e) {
      BetterStackLogger.error(
        'CampfireService: Dio error',
        data: {'status': e.response?.statusCode, 'type': e.type.name},
      );
      return false;
    } catch (e) {
      BetterStackLogger.error(
        'CampfireService: unexpected error',
        data: {'failureType': e.runtimeType.toString()},
      );
      return false;
    }
  }
}
