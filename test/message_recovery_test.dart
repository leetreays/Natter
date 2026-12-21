import 'package:flutter_test/flutter_test.dart';
import 'package:natter/messaging/message_recovery.dart';

const identity = RecoveryIdentity('auth-a','parent-a','child-a');
const sender = <String, dynamic>{
  'senderUid': 'child-a', 'senderParentId': 'parent-a', 'text': 'Hello',
};

void main() {
  RecoveryEvidence classify({
    bool cache = false, bool pending = false, bool exists = false,
    Map<String, dynamic>? data,
  }) => classifyRecoveryEvidence(isFromCache: cache, hasPendingWrites: pending,
      exists: exists, data: data, identity: identity);

  test('session scope binds anonymous identity, parent and child', () {
    expect(identity.scope, '["auth-a","parent-a","child-a"]');
    expect(identity.scope, isNot(const RecoveryIdentity('auth-b','parent-a','child-a').scope));
    expect(identity.scope, isNot(const RecoveryIdentity('auth-a','parent-b','child-a').scope));
    expect(identity.scope, isNot(const RecoveryIdentity('auth-a','parent-a','child-b').scope));
  });

  test('only server-confirmed missing document is absent', () {
    expect(classify(), RecoveryEvidence.absent);
    expect(classify(cache: true), RecoveryEvidence.unconfirmed);
    expect(classify(pending: true), RecoveryEvidence.pending);
  });

  test('cached or locally pending existing bubble is not acknowledgement', () {
    expect(classify(cache: true, exists: true, data: sender), RecoveryEvidence.unconfirmed);
    expect(classify(pending: true, exists: true, data: sender), RecoveryEvidence.pending);
  });

  test('matching server document acknowledges the submitted ID', () {
    expect(classify(exists: true, data: sender), RecoveryEvidence.acknowledged);
  });

  test('another child or parent cannot acknowledge this recovery record', () {
    expect(classify(exists: true, data: {...sender, 'senderUid': 'child-b'}), RecoveryEvidence.conflict);
    expect(classify(exists: true, data: {...sender, 'senderParentId': 'parent-b'}), RecoveryEvidence.conflict);
  });

  test('same-ID retry recognizes exact text and does not overwrite', () {
    expect(existingRetryResult(sender, identity, 'Hello'), RecoveryRetryResult.alreadySame);
    expect(existingRetryResult(sender, identity, 'Edited'), RecoveryRetryResult.alreadyDifferent);
    expect(() => existingRetryResult({...sender, 'senderUid': 'other'}, identity, 'Hello'),
        throwsStateError);
  });

  test('fresh overnight Quiet Hours protect restored messages', () {
    const profile = {'quietHoursEnabled': true, 'quietStartHour': 20, 'quietEndHour': 7};
    expect(quietHoursActive(profile, DateTime(2026,12,21,20)), isTrue);
    expect(quietHoursActive(profile, DateTime(2026,12,22,6,59)), isTrue);
    expect(quietHoursActive(profile, DateTime(2026,12,22,7)), isFalse);
  });

  test('fresh daytime Quiet Hours and disabled settings are honoured', () {
    const profile = {'quietHoursEnabled': true, 'quietStartHour': 10, 'quietEndHour': 15};
    expect(quietHoursActive(profile, DateTime(2026,12,21,10)), isTrue);
    expect(quietHoursActive(profile, DateTime(2026,12,21,15)), isFalse);
    expect(quietHoursActive({'quietHoursEnabled': false}, DateTime(2026,12,21,10)), isFalse);
    expect(() => quietHoursActive({...profile, 'quietStartHour': 25}, DateTime(2026,12,21,10)),
        throwsStateError);
  });
}
