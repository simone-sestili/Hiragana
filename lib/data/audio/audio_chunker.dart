import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/logging/betterstack_logger.dart';

/// Splits long audio files into chunks for transcription.
///
/// Uses Android's native MediaExtractor + MediaMuxer via a platform channel
/// to split audio without re-encoding and without any external dependency.
///
/// The Azure OpenAI transcription API truncates output for recordings
/// longer than ~10 minutes. This service splits such recordings into
/// 9-minute chunks with a 10-second overlap so that no content is lost.
class AudioChunker {
  static const _channel = MethodChannel('com.simos.hiragana/audio_split');

  /// Maximum chunk duration in seconds (9 minutes).
  static const int chunkDurationSeconds = 9 * 60;

  /// Overlap between consecutive chunks in seconds.
  static const int overlapSeconds = 10;

  /// Returns a list of audio file paths ready for transcription.
  ///
  /// If [duration] <= 9 minutes the list contains only [filePath] (the
  /// original file — no temporary files are created).
  ///
  /// Otherwise, temporary chunk files are created via the native platform
  /// channel and their paths are returned.  Call [cleanupChunks] after
  /// transcription to remove them.
  static Future<List<String>> splitIfNeeded({
    required String filePath,
    required Duration duration,
  }) async {
    if (duration.inSeconds <= chunkDurationSeconds) {
      return [filePath];
    }

    final tempDir = await getTemporaryDirectory();
    final outputDir = '${tempDir.path}/audio_chunks';

    BetterStackLogger.info('Splitting audio into chunks', data: {
      'filePath': filePath,
      'durationSec': duration.inSeconds,
      'chunkDurationSec': chunkDurationSeconds,
      'overlapSec': overlapSeconds,
    });

    try {
      final result = await _channel.invokeMethod<List<dynamic>>('splitAudio', {
        'filePath': filePath,
        'chunkDurationSec': chunkDurationSeconds,
        'overlapSec': overlapSeconds,
        'outputDir': outputDir,
      });

      final chunks = result?.cast<String>() ?? [];

      BetterStackLogger.info('Audio split into ${chunks.length} chunks', data: {
        'chunkCount': chunks.length,
      });

      return chunks;
    } on PlatformException catch (e) {
      BetterStackLogger.error('Native audio split failed', data: {
        'code': e.code,
        'message': e.message,
      });
      rethrow;
    }
  }

  /// Deletes temporary chunk files.
  ///
  /// Safe to call with paths that no longer exist. Does NOT delete the
  /// original recording file (it is never in this list when chunking
  /// was performed).
  static Future<void> cleanupChunks(List<String> chunkPaths) async {
    for (final path in chunkPaths) {
      try {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (e) {
        BetterStackLogger.warn('Failed to clean up chunk', data: {
          'path': path,
          'error': e.toString(),
        });
      }
    }

    // Remove the directory if empty.
    try {
      final tempDir = await getTemporaryDirectory();
      final chunkDir = Directory('${tempDir.path}/audio_chunks');
      if (await chunkDir.exists()) {
        final contents = await chunkDir.list().toList();
        if (contents.isEmpty) {
          await chunkDir.delete();
        }
      }
    } catch (_) {}
  }
}
