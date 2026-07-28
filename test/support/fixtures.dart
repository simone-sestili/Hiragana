import 'package:hiragana/domain/entities/semantic_block.dart';
import 'package:hiragana/domain/entities/transcription_session.dart';

final DateTime fixtureTime = DateTime.utc(2026, 1, 2, 12);

BlockVersion buildVersion({
  String id = 'version-1',
  String text = 'Original thought',
  BlockVersionType type = BlockVersionType.original,
  int? inputTokens,
  int? outputTokens,
}) {
  return BlockVersion(
    id: id,
    text: text,
    createdAt: fixtureTime,
    type: type,
    inputTokens: inputTokens,
    outputTokens: outputTokens,
  );
}

SemanticBlock buildBlock({
  String id = 'block-1',
  String sessionId = 'session-1',
  List<BlockVersion>? versions,
  int activeVersionIndex = 0,
}) {
  return SemanticBlock(
    id: id,
    sessionId: sessionId,
    orderIndex: 0,
    rawText: 'Original thought',
    versions: versions ?? [buildVersion()],
    activeVersionIndex: activeVersionIndex,
    status: BlockStatus.raw,
    createdAt: fixtureTime,
    updatedAt: fixtureTime,
  );
}

TranscriptionSession buildSession({
  String id = 'session-1',
  List<SemanticBlock>? blocks,
  String? rawTranscription = 'One clear thought',
}) {
  return TranscriptionSession(
    id: id,
    title: 'Fixture session',
    status: SessionStatus.completed,
    rawTranscription: rawTranscription,
    blocks: blocks ?? [buildBlock(sessionId: id)],
    recordingDuration: const Duration(seconds: 65),
    languageCode: 'en',
    createdAt: fixtureTime,
    updatedAt: fixtureTime,
    tags: const ['fixture'],
  );
}
