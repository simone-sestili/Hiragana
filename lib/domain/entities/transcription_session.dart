import 'package:equatable/equatable.dart';
import 'semantic_block.dart';

/// Recording session status
enum SessionStatus {
  /// Session created but not started
  created('Created'),
  
  /// Recording in progress
  recording('Recording'),
  
  /// Recording paused
  paused('Paused'),
  
  /// Transcribing audio
  transcribing('Transcribing'),
  
  /// Processing blocks
  processing('Processing'),
  
  /// Session complete
  completed('Completed'),
  
  /// Session failed
  failed('Failed');
  
  final String displayName;
  const SessionStatus(this.displayName);
}

/// Represents a complete transcription session.
/// 
/// A session contains:
/// - The original audio recording
/// - The raw transcription
/// - Semantic blocks derived from the transcription
/// - Metadata and statistics
class TranscriptionSession extends Equatable {
  /// Unique identifier
  final String id;
  
  /// User-editable title (auto-generated initially)
  final String title;
  
  /// Session status
  final SessionStatus status;
  
  /// Path to audio file (if saved)
  final String? audioFilePath;
  
  /// Complete raw transcription text
  final String? rawTranscription;
  
  /// Semantic blocks extracted from transcription
  final List<SemanticBlock> blocks;
  
  /// Recording duration
  final Duration? recordingDuration;
  
  /// Detected language
  final String? languageCode;
  
  /// When session was created
  final DateTime createdAt;
  
  /// When session was last modified
  final DateTime updatedAt;
  
  /// Total tokens used in this session
  final int totalTokensUsed;
  
  /// Estimated cost for this session (USD)
  final double estimatedCost;
  
  /// Error message if session failed
  final String? errorMessage;
  
  /// Custom tags for organization
  final List<String> tags;
  
  /// Whether session is favorited
  final bool isFavorite;
  
  /// Custom metadata
  final Map<String, dynamic>? metadata;
  
  const TranscriptionSession({
    required this.id,
    required this.title,
    required this.status,
    this.audioFilePath,
    this.rawTranscription,
    required this.blocks,
    this.recordingDuration,
    this.languageCode,
    required this.createdAt,
    required this.updatedAt,
    this.totalTokensUsed = 0,
    this.estimatedCost = 0.0,
    this.errorMessage,
    this.tags = const [],
    this.isFavorite = false,
    this.metadata,
  });
  
  /// Total word count from raw transcription text
  int get totalWordCount {
    final text = rawTranscription;
    if (text == null || text.isEmpty) return 0;
    return text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  }
  
  /// Output tokens used in this session (from metadata)
  int get outputTokens => metadata?['outputTokens'] as int? ?? 0;

  /// Total character count from raw transcription text
  int get totalCharacterCount {
    return rawTranscription?.length ?? 0;
  }
  
  /// Number of processed blocks
  int get processedBlockCount => 
      blocks.where((b) => b.hasBeenProcessed).length;
  
  /// Whether all blocks have been processed
  bool get isFullyProcessed => 
      blocks.isNotEmpty && blocks.every((b) => b.hasBeenProcessed);
  
  /// Current simplified text (all block current texts joined)
  String get currentText => blocks.map((b) => b.currentText).join('\n\n');
  
  /// Recording duration formatted as MM:SS or HH:MM:SS
  String get formattedDuration {
    if (recordingDuration == null) return '--:--';
    final duration = recordingDuration!;
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  
  /// Creates a preview of the content (first 100 chars)
  String get preview {
    final text = rawTranscription ?? currentText;
    if (text.length <= 100) return text;
    return '${text.substring(0, 100)}...';
  }
  
  /// Updates a specific block within the session
  TranscriptionSession updateBlock(SemanticBlock updatedBlock) {
    final updatedBlocks = blocks.map((b) {
      return b.id == updatedBlock.id ? updatedBlock : b;
    }).toList();
    
    final tokenSum = updatedBlocks.fold<int>(0, (sum, b) => sum + b.totalTokensUsed);
    
    return copyWith(
      blocks: updatedBlocks,
      updatedAt: DateTime.now(),
      totalTokensUsed: tokenSum,
    );
  }
  
  TranscriptionSession copyWith({
    String? title,
    SessionStatus? status,
    String? audioFilePath,
    String? rawTranscription,
    List<SemanticBlock>? blocks,
    Duration? recordingDuration,
    String? languageCode,
    DateTime? updatedAt,
    int? totalTokensUsed,
    double? estimatedCost,
    String? errorMessage,
    List<String>? tags,
    bool? isFavorite,
    Map<String, dynamic>? metadata,
  }) {
    return TranscriptionSession(
      id: id,
      title: title ?? this.title,
      status: status ?? this.status,
      audioFilePath: audioFilePath ?? this.audioFilePath,
      rawTranscription: rawTranscription ?? this.rawTranscription,
      blocks: blocks ?? this.blocks,
      recordingDuration: recordingDuration ?? this.recordingDuration,
      languageCode: languageCode ?? this.languageCode,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      totalTokensUsed: totalTokensUsed ?? this.totalTokensUsed,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      errorMessage: errorMessage,
      tags: tags ?? this.tags,
      isFavorite: isFavorite ?? this.isFavorite,
      metadata: metadata ?? this.metadata,
    );
  }
  
  /// JSON serialization
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'status': status.name,
    'audioFilePath': audioFilePath,
    'rawTranscription': rawTranscription,
    'blocks': blocks.map((b) => b.toJson()).toList(),
    'recordingDurationMs': recordingDuration?.inMilliseconds ?? 0,
    'languageCode': languageCode,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'totalTokensUsed': totalTokensUsed,
    'estimatedCost': estimatedCost,
    'errorMessage': errorMessage,
    'tags': tags,
    'isFavorite': isFavorite,
    'metadata': metadata,
  };
  
  /// JSON deserialization
  factory TranscriptionSession.fromJson(Map<String, dynamic> json) {
    return TranscriptionSession(
      id: json['id'] as String,
      title: json['title'] as String,
      status: SessionStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => SessionStatus.created,
      ),
      audioFilePath: json['audioFilePath'] as String?,
      rawTranscription: json['rawTranscription'] as String?,
      blocks: (json['blocks'] as List)
          .map((b) => SemanticBlock.fromJson(b as Map<String, dynamic>))
          .toList(),
      recordingDuration: Duration(milliseconds: json['recordingDurationMs'] as int? ?? 0),
      languageCode: json['languageCode'] as String? ?? 'it',
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      totalTokensUsed: json['totalTokensUsed'] as int? ?? 0,
      estimatedCost: json['estimatedCost'] as double? ?? 0.0,
      errorMessage: json['errorMessage'] as String?,
      tags: (json['tags'] as List?)?.cast<String>() ?? [],
      isFavorite: json['isFavorite'] as bool? ?? false,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }
  
  @override
  List<Object?> get props => [
    id, title, status, audioFilePath, rawTranscription, blocks,
    recordingDuration, languageCode, createdAt, updatedAt,
    totalTokensUsed, estimatedCost, errorMessage, tags, isFavorite, metadata,
  ];
}
