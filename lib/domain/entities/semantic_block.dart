import 'package:equatable/equatable.dart';

/// Represents a single version of a semantic block's content.
///
/// The versioning system allows users to:
/// - Undo/redo changes
/// - Compare different AI rewrites
/// - Restore previous versions
class BlockVersion extends Equatable {
  /// Unique identifier for this version
  final String id;

  /// The text content for this version
  final String text;

  /// When this version was created
  final DateTime createdAt;

  /// What operation created this version
  final BlockVersionType type;

  /// AI rewrite mode used (if applicable)
  final String? rewriteMode;

  /// Provider used for this version (if AI-generated)
  final String? provider;

  /// Model used for this version (if AI-generated)
  final String? model;

  /// Input tokens used (if AI-generated)
  final int? inputTokens;

  /// Output tokens used (if AI-generated)
  final int? outputTokens;

  /// Processing time in milliseconds
  final int? processingTimeMs;

  const BlockVersion({
    required this.id,
    required this.text,
    required this.createdAt,
    required this.type,
    this.rewriteMode,
    this.provider,
    this.model,
    this.inputTokens,
    this.outputTokens,
    this.processingTimeMs,
  });

  /// Total tokens for this version
  int get totalTokens => (inputTokens ?? 0) + (outputTokens ?? 0);

  @override
  List<Object?> get props => [
    id,
    text,
    createdAt,
    type,
    rewriteMode,
    provider,
    model,
    inputTokens,
    outputTokens,
    processingTimeMs,
  ];
}

/// Types of block version changes
enum BlockVersionType {
  /// Original transcription
  original('Original'),

  /// AI simplified
  simplified('Simplified'),

  /// AI clarified
  clarified('Clarified'),

  /// AI compressed
  compressed('Compressed'),

  /// AI expanded
  expanded('Expanded'),

  /// AI rephrased
  rephrased('Rephrased'),

  /// AI structured
  structured('Structured'),

  /// Executive summary
  executive('Executive'),

  /// Notes format
  notes('Notes'),

  /// User manual edit
  manual('Manual Edit'),

  /// Merged from other blocks
  merged('Merged'),

  /// Reverted to previous
  reverted('Reverted');

  final String displayName;
  const BlockVersionType(this.displayName);
}

/// Block processing status
enum BlockStatus {
  /// Just created, not processed
  raw('Raw'),

  /// Currently being processed by AI
  processing('Processing...'),

  /// Successfully processed
  processed('Processed'),

  /// Processing failed
  failed('Failed');

  final String displayName;
  const BlockStatus(this.displayName);
}

/// A semantic block representing a coherent chunk of thought.
///
/// This is the CORE unit of the Hiragana system.
/// Each block:
/// - Contains the raw transcription
/// - Has a version history for all transformations
/// - Tracks its own token usage
/// - Can be independently processed
class SemanticBlock extends Equatable {
  /// Unique identifier
  final String id;

  /// Parent transcription session ID
  final String sessionId;

  /// Order index within the session
  final int orderIndex;

  /// Original raw transcription text (NEVER modified)
  final String rawText;

  /// Complete version history
  final List<BlockVersion> versions;

  /// Index of the currently active version
  final int activeVersionIndex;

  /// Current processing status
  final BlockStatus status;

  /// Error message if processing failed
  final String? errorMessage;

  /// When this block was created
  final DateTime createdAt;

  /// When this block was last modified
  final DateTime updatedAt;

  /// Start timestamp in the audio (if available)
  final Duration? audioStartTime;

  /// End timestamp in the audio (if available)
  final Duration? audioEndTime;

  /// Confidence score from transcription (0-1)
  final double? confidenceScore;

  /// Detected language code
  final String? languageCode;

  /// Custom metadata
  final Map<String, dynamic>? metadata;

  const SemanticBlock({
    required this.id,
    required this.sessionId,
    required this.orderIndex,
    required this.rawText,
    required this.versions,
    required this.activeVersionIndex,
    required this.status,
    this.errorMessage,
    required this.createdAt,
    required this.updatedAt,
    this.audioStartTime,
    this.audioEndTime,
    this.confidenceScore,
    this.languageCode,
    this.metadata,
  });

  /// Gets the currently active version
  BlockVersion get activeVersion => versions[activeVersionIndex];

  /// Gets the current display text
  String get currentText => activeVersion.text;

  /// Whether this block has been processed (has more than just the original)
  bool get hasBeenProcessed => versions.length > 1;

  /// Whether we can undo (go to previous version)
  bool get canUndo => activeVersionIndex > 0;

  /// Whether we can redo (go to next version)
  bool get canRedo => activeVersionIndex < versions.length - 1;

  /// Total tokens used across all versions
  int get totalTokensUsed => versions.fold(0, (sum, v) => sum + v.totalTokens);

  /// Word count of current text
  int get wordCount => currentText.split(RegExp(r'\s+')).length;

  /// Character count of current text
  int get characterCount => currentText.length;

  /// Creates a new block with an added version
  SemanticBlock addVersion(BlockVersion version) {
    return copyWith(
      versions: [...versions, version],
      activeVersionIndex: versions.length, // Point to new version
      updatedAt: DateTime.now(),
    );
  }

  /// Creates a new block with a different active version
  SemanticBlock setActiveVersion(int index) {
    if (index < 0 || index >= versions.length) {
      throw RangeError('Version index out of range');
    }
    return copyWith(activeVersionIndex: index, updatedAt: DateTime.now());
  }

  /// Undo - go to previous version
  SemanticBlock undo() {
    if (!canUndo) return this;
    return setActiveVersion(activeVersionIndex - 1);
  }

  /// Redo - go to next version
  SemanticBlock redo() {
    if (!canRedo) return this;
    return setActiveVersion(activeVersionIndex + 1);
  }

  SemanticBlock copyWith({
    int? orderIndex,
    List<BlockVersion>? versions,
    int? activeVersionIndex,
    BlockStatus? status,
    String? errorMessage,
    DateTime? updatedAt,
    Duration? audioStartTime,
    Duration? audioEndTime,
    double? confidenceScore,
    String? languageCode,
    Map<String, dynamic>? metadata,
  }) {
    return SemanticBlock(
      id: id,
      sessionId: sessionId,
      orderIndex: orderIndex ?? this.orderIndex,
      rawText: rawText,
      versions: versions ?? this.versions,
      activeVersionIndex: activeVersionIndex ?? this.activeVersionIndex,
      status: status ?? this.status,
      errorMessage: errorMessage,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      audioStartTime: audioStartTime ?? this.audioStartTime,
      audioEndTime: audioEndTime ?? this.audioEndTime,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      languageCode: languageCode ?? this.languageCode,
      metadata: metadata ?? this.metadata,
    );
  }

  /// JSON serialization
  Map<String, dynamic> toJson() => {
    'id': id,
    'sessionId': sessionId,
    'orderIndex': orderIndex,
    'rawText': rawText,
    'versions': versions
        .map(
          (v) => {
            'id': v.id,
            'text': v.text,
            'createdAt': v.createdAt.toIso8601String(),
            'type': v.type.name,
            'rewriteMode': v.rewriteMode,
            'provider': v.provider,
            'model': v.model,
            'inputTokens': v.inputTokens,
            'outputTokens': v.outputTokens,
            'processingTimeMs': v.processingTimeMs,
          },
        )
        .toList(),
    'activeVersionIndex': activeVersionIndex,
    'status': status.name,
    'errorMessage': errorMessage,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'audioStartTimeMs': audioStartTime?.inMilliseconds,
    'audioEndTimeMs': audioEndTime?.inMilliseconds,
    'confidenceScore': confidenceScore,
    'languageCode': languageCode,
    'metadata': metadata,
  };

  /// JSON deserialization
  factory SemanticBlock.fromJson(Map<String, dynamic> json) {
    final versions = (json['versions'] as List).map((v) {
      final map = v as Map<String, dynamic>;
      return BlockVersion(
        id: map['id'] as String,
        text: map['text'] as String,
        createdAt: DateTime.parse(map['createdAt'] as String),
        type: BlockVersionType.values.firstWhere(
          (e) => e.name == map['type'],
          orElse: () => BlockVersionType.original,
        ),
        rewriteMode: map['rewriteMode'] as String?,
        provider: map['provider'] as String?,
        model: map['model'] as String?,
        inputTokens: map['inputTokens'] as int?,
        outputTokens: map['outputTokens'] as int?,
        processingTimeMs: map['processingTimeMs'] as int?,
      );
    }).toList();

    return SemanticBlock(
      id: json['id'] as String,
      sessionId: json['sessionId'] as String,
      orderIndex: json['orderIndex'] as int,
      rawText: json['rawText'] as String,
      versions: versions,
      activeVersionIndex: json['activeVersionIndex'] as int,
      status: BlockStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => BlockStatus.raw,
      ),
      errorMessage: json['errorMessage'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      audioStartTime: json['audioStartTimeMs'] != null
          ? Duration(milliseconds: json['audioStartTimeMs'] as int)
          : null,
      audioEndTime: json['audioEndTimeMs'] != null
          ? Duration(milliseconds: json['audioEndTimeMs'] as int)
          : null,
      confidenceScore: json['confidenceScore'] as double?,
      languageCode: json['languageCode'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  @override
  List<Object?> get props => [
    id,
    sessionId,
    orderIndex,
    rawText,
    versions,
    activeVersionIndex,
    status,
    errorMessage,
    createdAt,
    updatedAt,
    audioStartTime,
    audioEndTime,
    confidenceScore,
    languageCode,
    metadata,
  ];
}
