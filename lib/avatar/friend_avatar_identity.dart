import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';

import 'own_avatar_identity.dart';
import 'quiet_freeze_trace.dart';

/// Resolve only the other participant from a minimal server-owned view.
Object? friendSelectionFromView(
  Map<String, dynamic>? data, {
  required String viewerChildId,
  required String friendChildId,
}) {
  if (viewerChildId == friendChildId || data == null ||
      data.length != 2 || data['version'] != 1) return null;
  final selections = data['selections'];
  if (selections is! Map || selections.length != 2 ||
      !selections.containsKey(viewerChildId) ||
      !selections.containsKey(friendChildId)) return null;
  return selections[friendChildId];
}

/// The server authorises the avatar-only view against the conversation
/// and both server-owned membership references. Never read a friend's
/// private child profile. A temporary block keeps the same server view;
/// no special badge, styling or animation. Never display an unconfirmed cache.
class NatterFriendAvatarPortrait extends StatefulWidget {
  const NatterFriendAvatarPortrait({
    super.key,
    required this.conversationId,
    required this.viewer,
    required this.viewerChildId,
    required this.friendChildId,
    required this.sharingPaused,
    required this.fallback,
  });

  final String conversationId;
  final NatterOwnAvatarSource viewer;
  final String viewerChildId;
  final String friendChildId;
  final bool sharingPaused;
  final Widget fallback;

  @override
  State<NatterFriendAvatarPortrait> createState() => _NatterFriendAvatarPortraitState();
}

class _NatterFriendAvatarPortraitState extends State<NatterFriendAvatarPortrait> {
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _stream;
  bool _bootstrapRequested = false;
  String? _lastTrace;

  void _trace(String reason) {
    if (!quietFreezeDiagnostics || _lastTrace == reason) return;
    _lastTrace = reason;
    QuietFreezeTrace.add('${QuietFreezeTrace.conversation(widget.conversationId)} avatar $reason');
  }

  @override
  void initState() {
    super.initState();
    _bind();
  }

  void _bind() {
    _bootstrapRequested = false;
    _lastTrace = null;
    _trace('listener attached');
    _stream = widget.viewer.document.firestore.collection('conversations')
        .doc(widget.conversationId).collection('avatar_views').doc('current')
        .snapshots(includeMetadataChanges: true);
  }

  @override
  void didUpdateWidget(covariant NatterFriendAvatarPortrait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.conversationId != widget.conversationId ||
        oldWidget.viewer.authUid != widget.viewer.authUid ||
        oldWidget.viewerChildId != widget.viewerChildId ||
        oldWidget.friendChildId != widget.friendChildId) {
      _bind();
    } else if (oldWidget.sharingPaused && !widget.sharingPaused) {
      // If no portrait existed before the block, allow bootstrap on resume.
      _bootstrapRequested = false;
    }
  }

  void _bootstrap() {
    if (_bootstrapRequested || widget.sharingPaused || !widget.viewer.isCurrent) return;
    _bootstrapRequested = true;
    final conversationId = widget.conversationId;
    final viewer = widget.viewer;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || widget.conversationId != conversationId ||
          widget.viewer.authUid != viewer.authUid || widget.sharingPaused ||
          !viewer.isCurrent) return;
      try {
        await FirebaseFunctions.instanceFor(region: 'europe-west2')
            .httpsCallable('refreshFriendAvatarProjection')
            .call({'conversationId': conversationId});
        _trace('bootstrap completed');
      } catch (error) {
        _trace('bootstrap error=${QuietFreezeTrace.errorCode(error)}');
        // A denied or unavailable projection is an ordinary initials fallback.
        // Do not repeatedly call the backend on every rebuild.
      }
    });
  }

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        key: ValueKey((widget.conversationId, widget.viewer.authUid,
            widget.viewerChildId, widget.friendChildId)),
        stream: _stream,
        builder: (context, snapshot) {
          final document = snapshot.data;
          if (!widget.viewer.isCurrent) {
            _trace('fallback session mismatch');
            return widget.fallback;
          }
          if (snapshot.hasError) {
            _trace('fallback listener error=${QuietFreezeTrace.errorCode(snapshot.error)}');
            return widget.fallback;
          }
          if (snapshot.connectionState != ConnectionState.active || document == null) {
            _trace('fallback waiting');
            return widget.fallback;
          }
          if (document.metadata.isFromCache || document.metadata.hasPendingWrites) {
            _trace('fallback cache=${document.metadata.isFromCache} pending=${document.metadata.hasPendingWrites}');
            return widget.fallback;
          }
          if (!document.exists) {
            _trace('fallback missing view paused=${widget.sharingPaused}');
            _bootstrap();
            return widget.fallback;
          }
          final selection = friendSelectionFromView(document.data(),
            viewerChildId: widget.viewerChildId,
            friendChildId: widget.friendChildId);
          _trace('confirmed view selectionPresent=${selection != null} paused=${widget.sharingPaused}');
          return NatterSavedAvatarPortrait(
            selectionData: selection,
            fallback: widget.fallback,
          );
        },
      );
}
