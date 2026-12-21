import 'dart:async';

import 'package:flutter/material.dart';

// Presentation only: no delay to checks, writes or acknowledgement.
const natterMessageStatusDelay = Duration(milliseconds: 650);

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

  bool clearIfCurrent(TextEditingController controller, int currentRevision) {
    if (!matches(controller.text, currentRevision)) return false;
    controller.clear();
    return true;
  }

  bool restoreIfEmpty(TextEditingController controller) {
    if (controller.text.isNotEmpty) return false;
    controller.value = TextEditingValue(
      text: text, selection: TextSelection.collapsed(offset: text.length),
    );
    return true;
  }
}

bool showPendingMessageStatus({
  required bool fromMe,
  required bool hasPendingWrites,
}) => fromMe && hasPendingWrites;

/// Pending does not necessarily mean offline; it means the server has not
/// acknowledged this local write. Acknowledgement is not a read receipt.
class NatterPendingMessageStatus extends StatefulWidget {
  const NatterPendingMessageStatus({super.key, this.label = 'Waiting to send'});
  final String label;

  @override
  State<NatterPendingMessageStatus> createState() => _NatterPendingMessageStatusState();
}

class _NatterPendingMessageStatusState extends State<NatterPendingMessageStatus> {
  Timer? _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(natterMessageStatusDelay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => !_visible
      ? const SizedBox.shrink()
      : Padding(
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
