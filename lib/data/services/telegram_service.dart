import 'package:dio/dio.dart';
import '../../core/constants/telegram_config.dart';
import '../../core/logging/betterstack_logger.dart';

/// Service for sending transcription content to a personal Telegram chat
/// via the Telegram Bot API.
///
/// All methods are static — no instantiation needed.
/// Errors are logged but never thrown; callers receive a [bool] result.
class TelegramService {
  static const String _apiBase = 'https://api.telegram.org';

  /// Telegram's character limit per message (UTF-16 code units).
  static const int _maxMessageLength = 4096;

  // ── Public API ────────────────────────────────────────────────────────────

  /// Send a full transcription to [chatId].
  ///
  /// Sends two sequences in order:
  ///   1. A themed divider message identifying the session.
  ///   2. The transcription text, split into multiple messages if it exceeds
  ///      [_maxMessageLength] characters.
  ///
  /// Returns [true] only if every message was delivered successfully.
  static Future<bool> sendTranscription({
    required String chatId,
    required String transcription,
    String? sessionTitle,
    int? wordCount,
    DateTime? recordedAt,
  }) async {
    final trimmedChatId = chatId.trim();
    if (!_isConfigured(trimmedChatId)) return false;

    // Divider: plain text only — avoids any HTML-parsing issue.
    // The <b> tags are stripped so the plain text still reads cleanly.
    final plainDivider = _buildPlainDivider(
      title: sessionTitle,
      wordCount: wordCount,
      recordedAt: recordedAt,
    );

    BetterStackLogger.info(
      'TelegramService: sending divider',
      data: {
        'chatIdPrefix': trimmedChatId.length > 4
            ? '${trimmedChatId.substring(0, 4)}…'
            : '(short)',
        'dividerLength': plainDivider.length,
      },
    );

    if (!await _sendMessage(
      chatId: trimmedChatId,
      text: plainDivider,
      parseMode: null,
    )) return false;

    final chunks = _splitText(transcription);
    BetterStackLogger.info(
      'TelegramService: sending transcript',
      data: {
        'totalChars': transcription.length,
        'chunks': chunks.length,
      },
    );

    for (int i = 0; i < chunks.length; i++) {
      BetterStackLogger.debug(
        'TelegramService: sending chunk ${i + 1}/${chunks.length}',
        data: {'chunkLength': chunks[i].length},
      );
      if (!await _sendMessage(
        chatId: trimmedChatId,
        text: chunks[i],
        parseMode: null,
      )) return false;
    }
    return true;
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  static bool _isConfigured(String chatId) {
    final token = TelegramConfig.botToken;
    if (token.isEmpty || token == 'YOUR_BOT_TOKEN_HERE') {
      BetterStackLogger.warn('TelegramService: bot token not configured');
      return false;
    }
    if (chatId.isEmpty) {
      BetterStackLogger.warn('TelegramService: chat ID is empty');
      return false;
    }
    BetterStackLogger.debug(
      'TelegramService: config OK',
      data: {
        'tokenPrefix': token.length > 8 ? '${token.substring(0, 8)}…' : '(short)',
        'chatIdLength': chatId.length,
      },
    );
    return true;
  }

  /// Build a plain-text divider (no HTML markup).
  static String _buildPlainDivider({
    String? title,
    int? wordCount,
    DateTime? recordedAt,
  }) {
    final d = recordedAt ?? DateTime.now();
    final dateStr =
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}'
        '  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

    final buf = StringBuffer();
    buf.writeln('🎙️  ひらがな  ·  nuovo pensiero catturato ✨');
    buf.writeln('━━━━━━━━━━━━━━━━━━━━━━━━');
    if (title != null && title.isNotEmpty) {
      buf.writeln('📌  $title');
    }
    buf.writeln('📅  $dateStr');
    if (wordCount != null) {
      buf.writeln('🔤  $wordCount ${wordCount == 1 ? 'parola' : 'parole'}');
    }
    buf.write('━━━━━━━━━━━━━━━━━━━━━━━━');
    return buf.toString();
  }

  /// Split [text] into chunks that each fit within [_maxMessageLength].
  ///
  /// Splitting is attempted at whitespace boundaries; if none are found in
  /// the window, a hard cut is made at the limit.
  static List<String> _splitText(String text) {
    if (text.length <= _maxMessageLength) return [text];

    final chunks = <String>[];
    int start = 0;
    while (start < text.length) {
      int end = (start + _maxMessageLength).clamp(0, text.length);
      if (end < text.length) {
        // Walk back to the nearest whitespace to avoid splitting mid-word
        int boundary = end;
        while (boundary > start &&
            text[boundary] != ' ' &&
            text[boundary] != '\n') {
          boundary--;
        }
        if (boundary > start) end = boundary;
      }
      chunks.add(text.substring(start, end).trim());
      start = end + 1;
    }
    return chunks.where((c) => c.isNotEmpty).toList();
  }

  /// POST a single message to the Telegram Bot API.
  ///
  /// Pass [parseMode] as `null` to send plain text (no markup parsing).
  /// Use `'HTML'` for messages with controlled `<b>` / `<i>` tags.
  static Future<bool> _sendMessage({
    required String chatId,
    required String text,
    String? parseMode,
  }) async {
    final url = '$_apiBase/bot${TelegramConfig.botToken}/sendMessage';

    final payload = <String, dynamic>{
      'chat_id': chatId,
      'text': text,
      if (parseMode != null && parseMode.isNotEmpty) 'parse_mode': parseMode,
    };

    BetterStackLogger.debug(
      'TelegramService: POST sendMessage',
      data: {
        'chatId': chatId,
        'textLength': text.length,
        'parseMode': parseMode ?? 'none',
        'textPreview':
            text.length > 80 ? '${text.substring(0, 80)}…' : text,
      },
    );

    try {
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {'Content-Type': 'application/json'},
      ));

      final response = await dio.post<Map<String, dynamic>>(url, data: payload);

      if (response.statusCode == 200) {
        BetterStackLogger.info('TelegramService: message delivered OK');
        return true;
      }
      BetterStackLogger.warn(
        'TelegramService: unexpected status',
        data: {
          'status': response.statusCode,
          'body': response.data?.toString() ?? '',
        },
      );
      return false;
    } on DioException catch (e) {
      BetterStackLogger.error(
        'TelegramService: Dio error',
        data: {
          'dioMessage': e.message ?? '',
          'status': e.response?.statusCode,
          // This is the critical field — contains Telegram's error description
          'telegramError': e.response?.data?.toString() ?? 'no body',
          'type': e.type.name,
        },
      );
      return false;
    } catch (e) {
      BetterStackLogger.error(
        'TelegramService: unexpected error',
        data: {'error': e.toString()},
      );
      return false;
    }
  }
}

