import 'package:flutter/material.dart';

/// Local UI state only: never persisted to a Firestore message.
class SubmittedMessageDraft {
  const SubmittedMessageDraft({
    required this.messageId,
    required this.text,
    required this.revision,
  });

  final String messageId;
  final String text;
  final int revision;

  /// Text equality alone could clear a newer draft with identical wording.
  bool matches(String currentText, int currentRevision) =>
      currentRevision == revision && currentText.trim() == text.trim();
}

bool showPendingMessageStatus({
  required bool fromMe,
  required bool hasPendingWrites,
}) => fromMe && hasPendingWrites;

/// Pending does not necessarily mean offline; it means the server has not
/// acknowledged this local write. Acknowledgement is not a read receipt.
class NatterPendingMessageStatus extends StatelessWidget {
  const NatterPendingMessageStatus({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 2, bottom: 4, right: 8),
    child: Semantics(
      liveRegion: true,
      child: const Align(
        alignment: Alignment.centerRight,
        child: Text(
          'Waiting to send',
          style: TextStyle(
            color: Color(0xFFC1CFE2),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

/// The actual text remains in the controller until server acknowledgement.
/// Replacing only its visual field prevents two copies of the submitted text
/// appearing at once. The status is not proof that a local bubble exists.
class NatterRetainedDraftNotice extends StatelessWidget {
  const NatterRetainedDraftNotice({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xD1102744),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0x24FFFFFF)),
    ),
    child: Semantics(
      liveRegion: true,
      child: const Text(
        'Sending… Your draft is kept until confirmed.',
        style: TextStyle(
          color: Color(0xFFD0DCEC),
          fontSize: 13,
          height: 1.25,
        ),
      ),
    ),
  );
}
