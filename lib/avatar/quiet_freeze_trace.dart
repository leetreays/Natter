import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';

/// Temporary, local-only diagnostics. Disabled unless explicitly enabled
/// at build time. Never record names, message contents, codes, UIDs or paths.
const quietFreezeDiagnostics = bool.fromEnvironment('NATTER_QUIET_FREEZE_DIAGNOSTICS');

class QuietFreezeTrace {
  static final _lines = <String>[];
  static final _aliases = <String, int>{};
  static int _sequence = 0;
  static final _tileStates = <String, String>{};

  static void tile(String id, {required bool eligible, required bool paused}) {
    if (!quietFreezeDiagnostics) return;
    final state = 'tile avatarEligible=$eligible paused=$paused';
    if (_tileStates[id] == state) return;
    _tileStates[id] = state;
    add('${conversation(id)} $state');
  }

  static String conversation(String id) {
    if (!quietFreezeDiagnostics) return '';
    return 'chat#${_aliases.putIfAbsent(id, () => _aliases.length + 1)}';
  }

  static void add(String event) {
    if (!quietFreezeDiagnostics) return;
    _lines.add('${++_sequence} $event');
    if (_lines.length > 240) _lines.removeAt(0);
  }

  static String errorCode(Object? error) {
    if (error is FirebaseException) {
      final code = error.code;
      if (RegExp(r'^[a-zA-Z0-9_-]{1,64}$').hasMatch(code)) return code;
    }
    return 'other-error';
  }

  static Future<void> show(BuildContext context) async {
    if (!quietFreezeDiagnostics) return;
    final report = _lines.join('\n');
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Quiet Freeze diagnostics'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: SelectableText(report.isEmpty ? 'No events yet.' : report,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
          ),
        ),
        actions: [
          TextButton(onPressed: () async {
            await Clipboard.setData(ClipboardData(text: report));
            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
          }, child: const Text('Copy report')),
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close')),
        ],
      ),
    );
  }
}
