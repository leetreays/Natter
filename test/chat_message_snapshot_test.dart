import 'package:flutter_test/flutter_test.dart';
import 'package:natter/messaging/chat_message_snapshot.dart';
import 'package:natter/messaging/message_recovery.dart';

void main() {
  ChatMessageSnapshot batch({
    bool cache = false, bool pending = false,
    List<Map<String, dynamic>> rows = const [],
  }) => ChatMessageSnapshot(
    messages: rows, isFromCache: cache, hasPendingWrites: pending,
  );

  test('only a server-confirmed empty query can show the starting greeting', () {
    expect(batch().isConfirmedEmpty, isTrue);
    expect(batch(cache: true).isConfirmedEmpty, isFalse);
    expect(batch(pending: true).isConfirmedEmpty, isFalse);
    expect(batch(cache: true, pending: true).isConfirmedEmpty, isFalse);
  });

  test('cached history remains available without treating it as server-confirmed', () {
    const rows = <Map<String, dynamic>>[{'id': 'previous', 'text': 'Hello'}];
    final cached = batch(cache: true, rows: rows);
    expect(cached.messages, rows);
    expect(cached.isConfirmedEmpty, isFalse);
    expect(cached.serverConfirmed, isFalse);
    expect(batch(rows: rows).serverConfirmed, isTrue);
    expect(batch(rows: rows).isConfirmedEmpty, isFalse);
  });

  test('queued bubble owns status only for exact submitted message and sender', () {
    const rows = <Map<String, dynamic>>[
      {'id': 'pending', 'senderUid': 'a', 'localPendingWrite': true},
      {'id': 'ack', 'senderUid': 'a', 'localPendingWrite': false},
      {'id': 'other', 'senderUid': 'b', 'localPendingWrite': true},
    ];
    final cached = batch(cache: true, pending: true, rows: rows);
    expect(cached.containsPendingOutgoing('pending', 'a'), isTrue);
    expect(cached.containsPendingOutgoing('ack', 'a'), isFalse);
    expect(cached.containsPendingOutgoing('other', 'a'), isFalse);
    expect(cached.containsPendingOutgoing('missing', 'a'), isFalse);
    expect(cached.containsPendingOutgoing(null, 'a'), isFalse);
    expect(cached.containsPendingOutgoing('pending', null), isFalse);
  });

  test('unavailable recovery scan requests a silent retry, not a child action', () {
    const unavailable = RecoveryScan([], needsCheck: true);
    expect(unavailable.needsCheck, isTrue);
    expect(unavailable.hasUnconfirmedRecords, isFalse);
    const known = RecoveryScan([], needsCheck: true, hasUnconfirmedRecords: true);
    expect(known.hasUnconfirmedRecords, isTrue);
    expect(const RecoveryScan([]).needsCheck, isFalse);
    expect(const RecoveryScan([]).hasUnconfirmedRecords, isFalse);
  });
}
