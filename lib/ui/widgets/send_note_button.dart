import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/app_colors.dart';
import '../../data/services/note_sender.dart';
import '../../domain/entities/app_settings.dart';
import '../../providers/service_providers.dart';
import '../../providers/settings_provider.dart';

/// The "send" button of the transcription sheets.
///
/// A tap sends to the destination(s) used last time; a long press opens a menu
/// to pick others (Telegram, one Campfire Notes computer or all) and sends
/// right away. The last choice is remembered in the settings.
class SendNoteButton extends ConsumerStatefulWidget {
  const SendNoteButton({
    super.key,
    required this.transcription,
    required this.wordCount,
    required this.onError,
    required this.onSent,
    this.title,
    this.recordedAt,
    this.sessionId,
  });

  final String transcription;
  final int wordCount;
  final String? title;

  /// When the thought was recorded; defaults to the moment of sending.
  final DateTime? recordedAt;

  /// Identifies the transcription for retries; a new one is made if absent.
  final String? sessionId;

  /// Called with the message to show, or null to clear it.
  final ValueChanged<String?> onError;

  /// Called shortly after every destination has received the note.
  final VoidCallback onSent;

  @override
  ConsumerState<SendNoteButton> createState() => _SendNoteButtonState();
}

/// What the button and the long-press menu offer: Telegram, each computer, then
/// everything. [detail] is shown in the menu only.
List<({String target, String label, String? detail})> _options(
  AppSettings settings,
) => [
  (target: SendTarget.telegram, label: 'Telegram', detail: null),
  for (final d in settings.campfireDestinations)
    (target: d.id, label: d.displayName, detail: null),
  if (settings.campfireDestinations.isNotEmpty)
    (
      target: SendTarget.all,
      label: 'Tutti',
      detail: 'Telegram + ogni computer',
    ),
];

class _SendNoteButtonState extends ConsumerState<SendNoteButton> {
  /// Reused by every retry so the Campfire Notes server never creates two notes.
  late final String _idempotencyKey = widget.sessionId ?? const Uuid().v4();
  Set<String> _delivered = {};
  bool _sending = false;
  bool _sent = false;

  Future<void> _send(String target) async {
    setState(() => _sending = true);
    widget.onError(null);
    HapticFeedback.lightImpact();

    final outcome = await ref
        .read(noteSenderProvider)
        .send(
          OutgoingNote(
            transcription: widget.transcription,
            title: widget.title,
            recordedAt: widget.recordedAt ?? DateTime.now(),
            wordCount: widget.wordCount,
            idempotencyKey: _idempotencyKey,
          ),
          ref.read(settingsProvider),
          target,
          alreadyDelivered: _delivered,
        );

    if (!mounted) return;
    setState(() {
      _sending = false;
      _delivered = outcome.delivered;
      _sent = outcome.isComplete;
    });
    widget.onError(outcome.errorMessage);

    if (outcome.isComplete) {
      HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) widget.onSent();
      });
    }
  }

  Future<void> _chooseDestination() async {
    final settings = ref.read(settingsProvider);
    final current = settings.activeSendTarget;
    final chosen = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        // Scrolls when there are many computers.
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final option in _options(settings))
              ListTile(
                leading: const Icon(Icons.send_rounded),
                title: Text(option.label),
                subtitle: option.detail == null ? null : Text(option.detail!),
                trailing: option.target == current
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => Navigator.pop(context, option.target),
              ),
          ],
        ),
      ),
    );
    if (chosen == null || !mounted || _sending) return;

    ref.read(settingsProvider.notifier).updateSendTarget(chosen);
    // A different choice starts over; what was delivered before no longer counts.
    setState(() {
      _delivered = {};
      _sent = false;
    });
    await _send(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final target = settings.activeSendTarget;
    final options = _options(settings);
    final label = options.firstWhere((o) => o.target == target).label;

    return FilledButton.icon(
      onPressed: _sending ? null : () => _send(target),
      onLongPress: _sending ? null : _chooseDestination,
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _sending
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(
                _sent ? Icons.check : Icons.send_rounded,
                key: ValueKey(_sent),
              ),
      ),
      label: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _sending
            ? const Text('Invio...', key: ValueKey('sending'))
            : _sent
            ? const Text('Inviato!', key: ValueKey('sent'))
            // The arrow hints that a long press offers more destinations.
            : Row(
                key: ValueKey('idle-$target'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Text(label)),
                  const Icon(Icons.arrow_drop_down, size: 20),
                ],
              ),
      ),
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        backgroundColor: _sent ? AppColors.success : AppColors.primaryLight,
      ),
    );
  }
}
