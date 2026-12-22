import 'package:flutter_test/flutter_test.dart';
import 'package:natter/auth/child_code_claim_attempt.dart';

void main() {
  test('first claim is fresh; an ambiguous reply can reuse its exact identity', () {
    final attempt = ChildCodeClaimAttempt();
    expect(attempt.reuses('CODEAA', 'uid-a'), isFalse);
    attempt.begin('CODEAA', 'uid-a');
    expect(attempt.reuses(' codeaa ', 'uid-a'), isTrue);
    expect(() => attempt.requireCompatible('CODEAA', 'uid-a'), returnsNormally);
  });

  test('pending claim cannot use the same UID for a different code', () {
    final attempt = ChildCodeClaimAttempt()..begin('CODEAA', 'uid-a');
    expect(attempt.reuses('CODEBB', 'uid-a'), isFalse);
    expect(() => attempt.requireCompatible('CODEBB', 'uid-a'),
        throwsA(isA<ChildClaimNeedsRetry>()));
  });

  test('another Firebase identity is never treated as the same attempt', () {
    final attempt = ChildCodeClaimAttempt()..begin('CODEAA', 'uid-a');
    expect(attempt.reuses('CODEAA', 'uid-b'), isFalse);
    expect(attempt.reuses('CODEAA', null), isFalse);
  });

  test('definitive rejection or completed exit clears the in-memory attempt', () {
    final attempt = ChildCodeClaimAttempt()..begin('CODEAA', 'uid-a');
    attempt.clear();
    expect(attempt.reuses('CODEAA', 'uid-a'), isFalse);
    expect(() => attempt.requireCompatible('CODEBB', 'uid-a'), returnsNormally);
  });
}
