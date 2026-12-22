import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'message_recovery_stub.dart'
    if (dart.library.js_interop) 'message_recovery_web.dart' as storage;

class RecoveryIdentity {
  const RecoveryIdentity(this.authUid, this.parentId, this.childId);
  final String authUid, parentId, childId;
  String get scope => jsonEncode([authUid, parentId, childId]);
}

class RecoveryRecord {
  const RecoveryRecord({
    required this.messageId, required this.conversationId, required this.text,
    required this.expiresAt,
  });
  final String messageId, conversationId, text;
  final int expiresAt;
  factory RecoveryRecord.fromJson(Map<String, dynamic> json) => RecoveryRecord(
    messageId: json['messageId'] as String,
    conversationId: json['conversationId'] as String,
    text: json['text'] as String,
    expiresAt: (json['expiresAt'] as num).toInt(),
  );
  bool get expired => DateTime.now().millisecondsSinceEpoch >= expiresAt;
}

enum RecoveryEvidence { absent, acknowledged, pending, unconfirmed, conflict }

/// A local overlay, cached read, or unknown result is never proof of absence.
RecoveryEvidence classifyRecoveryEvidence({
  required bool isFromCache,
  required bool hasPendingWrites,
  required bool exists,
  required Map<String, dynamic>? data,
  required RecoveryIdentity identity,
}) {
  if (hasPendingWrites) return RecoveryEvidence.pending;
  if (isFromCache) return RecoveryEvidence.unconfirmed;
  if (!exists) return RecoveryEvidence.absent;
  return data?['senderUid'] == identity.childId &&
          data?['senderParentId'] == identity.parentId
      ? RecoveryEvidence.acknowledged : RecoveryEvidence.conflict;
}

/// Same-ID retry must never overwrite an existing message, including a late
/// acknowledgement of a previously edited or protected message.
enum RecoveryRetryResult { created, alreadySame, alreadyDifferent }

RecoveryRetryResult existingRetryResult(Map<String, dynamic>? data,
    RecoveryIdentity identity, String text) {
  if (data?['senderUid'] != identity.childId ||
      data?['senderParentId'] != identity.parentId) {
    throw StateError('Message ID could not be confirmed');
  }
  return data?['text'] == text ? RecoveryRetryResult.alreadySame
      : RecoveryRetryResult.alreadyDifferent;
}

class RecoveryAlreadySent implements Exception {
  const RecoveryAlreadySent();
}

/// Read strictly scoped, fresh profile and conversation state before offering
/// decrypted content for recovery. The caller must supply the current session
/// again after each asynchronous boundary.
class RecoveryScan {
  const RecoveryScan(this.records, {
    this.needsCheck = false,
    this.hasUnconfirmedRecords = false,
  });
  final List<RecoveryRecord> records;
  /// Internal scheduling signal: inability to query is not a child notice.
  final bool needsCheck;
  /// True only after this conversation's actual saved record was inspected
  /// and could not be reconciled. Never inferred from network/storage errors.
  final bool hasUnconfirmedRecords;
}

/// A limited series of recovery checks; a fresh server-backed connection or
/// an explicit child action can start a new series. No indefinite polling.
class RecoveryRecheckBudget {
  static const _delays = [
    Duration(seconds: 2),
    Duration(seconds: 4),
    Duration(seconds: 8),
  ];
  int _attempt = 0;

  Duration? get nextDelay => _attempt < _delays.length ? _delays[_attempt] : null;

  void consume() {
    if (_attempt < _delays.length) _attempt++;
  }

  void reset() => _attempt = 0;
}

class MessageRecoveryService {
  bool _suspended = false;
  int _generation = 0;
  String? _readyScope;
  Future<bool>? _preparing;

  bool current(RecoveryIdentity identity, RecoveryIdentity? Function() getCurrent) =>
      !_suspended && getCurrent()?.scope == identity.scope;

  void resume() { _suspended = false; }

  DocumentReference<Map<String, dynamic>> _profile(RecoveryIdentity identity) =>
      FirebaseFirestore.instance.collection('parents').doc(identity.parentId)
          .collection('children').doc(identity.childId);
  DocumentReference<Map<String, dynamic>> _conversation(String conversationId) =>
      FirebaseFirestore.instance.collection('conversations').doc(conversationId);

  Future<bool> _verifyProfile(RecoveryIdentity identity) async {
    final doc = await _profile(identity).get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 6));
    return doc.exists && !doc.metadata.isFromCache &&
        !doc.metadata.hasPendingWrites && doc.data()?['linkedAuthUid'] == identity.authUid;
  }

  Future<bool> prepare(RecoveryIdentity? identity, RecoveryIdentity? Function() getCurrent) async {
    if (!kIsWeb || identity == null || !current(identity, getCurrent)) return false;
    if (_readyScope == identity.scope) return true;
    final existing = _preparing;
    if (existing != null) {
      await existing;
      if (!current(identity, getCurrent)) return false;
      return _readyScope == identity.scope;
    }
    final generation = _generation;
    final operation = () async {
      try {
        if (!await _verifyProfile(identity) || !current(identity, getCurrent) ||
            generation != _generation) return false;
        final activated = await storage.activate(identity.scope);
        if (!activated || !current(identity, getCurrent) || generation != _generation) {
          return false;
        }
        _readyScope = identity.scope;
        return true;
      } catch (_) {
        return false;
      }
    }();
    _preparing = operation;
    try { return await operation; }
    finally { if (identical(_preparing, operation)) _preparing = null; }
  }

  Future<bool> stage(RecoveryIdentity identity, RecoveryIdentity? Function() getCurrent,
      String conversationId, String messageId, String text) async {
    if (!current(identity, getCurrent) || _readyScope != identity.scope) return false;
    try {
      final saved = await storage.save(identity.scope, jsonEncode({
        'messageId': messageId, 'conversationId': conversationId, 'text': text,
      }));
      return saved && current(identity, getCurrent);
    } catch (_) { return false; }
  }

  Future<bool> remove(RecoveryIdentity identity, String messageId) async {
    try { return await storage.remove(identity.scope, messageId); }
    catch (_) { return false; }
  }

  /// Called for a confirmed exit or a deliberate new sign-in, not a failed
  /// offline unlink. Wait for in-flight activation before purging the key.
  Future<void> reset() async {
    _suspended = true;
    _generation++;
    _readyScope = null;
    final pending = _preparing;
    if (pending != null) await pending;
    if (!kIsWeb) return;
    try { await storage.purgeAll(); }
    catch (_) { debugPrint('Natter: recovery cleanup could not be confirmed.'); }
  }

  Future<RecoveryEvidence> inspect(RecoveryIdentity identity,
      RecoveryIdentity? Function() getCurrent, String conversationId, String messageId) async {
    if (!current(identity, getCurrent)) return RecoveryEvidence.unconfirmed;
    try {
      final snapshot = await _conversation(conversationId).collection('messages')
          .doc(messageId).get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 6));
      if (!current(identity, getCurrent)) return RecoveryEvidence.unconfirmed;
      return classifyRecoveryEvidence(isFromCache: snapshot.metadata.isFromCache,
        hasPendingWrites: snapshot.metadata.hasPendingWrites, exists: snapshot.exists,
        data: snapshot.data(), identity: identity);
    } catch (_) { return RecoveryEvidence.unconfirmed; }
  }

  bool _participant(Map<String, dynamic>? data, RecoveryIdentity identity) {
    final ids = data?['participantChildIds'];
    final parents = data?['participantParentIds'];
    if (ids is! List || parents is! List) return false;
    final index = ids.indexOf(identity.childId);
    return index >= 0 && index < parents.length && parents[index] == identity.parentId;
  }

  Future<RecoveryScan> scan(RecoveryIdentity? identity,
      RecoveryIdentity? Function() getCurrent, String conversationId) async {
    if (identity == null || !kIsWeb) return const RecoveryScan([]);
    if (!await prepare(identity, getCurrent)) return const RecoveryScan([], needsCheck: true);
    try {
      if (!await _verifyProfile(identity) || !current(identity, getCurrent)) {
        return RecoveryScan([], needsCheck: current(identity, getCurrent));
      }
      final conversation = await _conversation(conversationId)
          .get(const GetOptions(source: Source.server)).timeout(const Duration(seconds: 6));
      if (!current(identity, getCurrent) || conversation.metadata.isFromCache ||
          conversation.metadata.hasPendingWrites || !_participant(conversation.data(), identity)) {
        return const RecoveryScan([], needsCheck: true);
      }
      final raw = jsonDecode(await storage.list(identity.scope, conversationId)) as List;
      if (!current(identity, getCurrent) || raw.isEmpty) return const RecoveryScan([]);
      final records = raw.map((item) => RecoveryRecord.fromJson(
        Map<String, dynamic>.from(item as Map))).toList();
      final recoverable = <RecoveryRecord>[];
      var unresolved = false;
      for (final record in records) {
        if (record.expired || record.conversationId != conversationId) continue;
        final evidence = await inspect(identity, getCurrent, conversationId, record.messageId);
        if (!current(identity, getCurrent)) return const RecoveryScan([]);
        switch (evidence) {
          case RecoveryEvidence.acknowledged:
            await remove(identity, record.messageId);
            break;
          case RecoveryEvidence.absent:
            recoverable.add(record);
            break;
          case RecoveryEvidence.pending:
            // The existing live bubble already communicates waiting.
            break;
          default:
            unresolved = true;
        }
      }
      if (!current(identity, getCurrent)) return const RecoveryScan([]);
      return RecoveryScan(recoverable, needsCheck: unresolved,
          hasUnconfirmedRecords: unresolved);
    } catch (_) { return const RecoveryScan([], needsCheck: true); }
  }

  /// Current Quiet Hours, exact owner, membership and both block directions
  /// are checked again at conditional creation. Existing normal send checks
  /// (including coaching) run before invoking this method.
  Future<RecoveryRetryResult> retry({
    required RecoveryIdentity identity,
    required RecoveryIdentity? Function() getCurrent,
    required String conversationId, required String messageId,
    required Map<String, dynamic> payload,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final conversation = _conversation(conversationId);
    final message = conversation.collection('messages').doc(messageId);
    final result = await firestore.runTransaction<int>((tx) async {
      if (!current(identity, getCurrent)) throw StateError('Child session changed');
      final existing = await tx.get(message);
      if (!current(identity, getCurrent)) throw StateError('Child session changed');
      if (existing.exists) {
        return existingRetryResult(existing.data(), identity, payload['text'] as String).index;
      }
      final profile = await tx.get(_profile(identity));
      final currentConversation = await tx.get(conversation);
      final data = currentConversation.data();
      final blocked = data?['blockedByChildIds'];
      if (!current(identity, getCurrent) ||
          profile.data()?['linkedAuthUid'] != identity.authUid ||
          !_participant(data, identity) ||
          data?['status'] != 'active' ||
          (blocked is List && blocked.isNotEmpty) ||
          quietHoursActive(profile.data(), DateTime.now())) {
        throw StateError('Message cannot be sent right now');
      }
      tx.set(message, payload);
      return RecoveryRetryResult.created.index;
    }, maxAttempts: 1);
    return RecoveryRetryResult.values[result];
  }
}

/// Mirror the existing local-time Quiet Hours policy using the fresh profile.
bool quietHoursActive(Map<String, dynamic>? data, DateTime now) {
  if (data?['quietHoursEnabled'] != true) return false;
  int value(String key, int fallback, int max) {
    final v = data?[key];
    if (v == null) return fallback;
    if (v is! int || v < 0 || v > max) throw StateError('Invalid Quiet Hours');
    return v;
  }
  final start = value('quietStartHour', 20, 23) * 60 + value('quietStartMinute', 0, 59);
  final end = value('quietEndHour', 7, 23) * 60 + value('quietEndMinute', 0, 59);
  final time = now.hour * 60 + now.minute;
  return start < end ? time >= start && time < end : time >= start || time < end;
}
