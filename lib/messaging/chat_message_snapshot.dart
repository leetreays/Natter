/// Retain the query's source metadata: an empty local cache is not proof
/// that a child has never chatted with this friend.
class ChatMessageSnapshot {
  const ChatMessageSnapshot({
    required this.messages,
    required this.isFromCache,
    required this.hasPendingWrites,
  });

  final List<Map<String, dynamic>> messages;
  final bool isFromCache;
  final bool hasPendingWrites;

  bool get serverConfirmed => !isFromCache && !hasPendingWrites;
  bool get isConfirmedEmpty => serverConfirmed && messages.isEmpty;

  /// The composer fallback is unnecessary only when the actual submitted
  /// sender bubble carries a local pending-write indicator.
  bool containsPendingOutgoing(String? messageId, String? childId) =>
      messageId != null && childId != null && messages.any((message) =>
          message['id'] == messageId && message['senderUid'] == childId &&
          message['localPendingWrite'] == true);
}
