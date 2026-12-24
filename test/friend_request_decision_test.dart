import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natter/main.dart' show friendRequestDecisionError;

void main() {
  test(
    'both decisions handle a concurrent winner without exposing details',
    () {
      final error = FirebaseFunctionsException(
        code: 'failed-precondition',
        details: 'closed',
        message: 'private',
      );
      for (final approving in [true, false]) {
        expect(
          friendRequestDecisionError(error, approving: approving),
          'This request is no longer pending.',
        );
      }
    },
  );

  test('an ineligible approval leaves the existing Block option available', () {
    final error = FirebaseFunctionsException(
      code: 'failed-precondition',
      message: 'private',
    );
    expect(
      friendRequestDecisionError(error, approving: true),
      contains('You can still block it'),
    );
    expect(
      friendRequestDecisionError(error, approving: false),
      contains('try again'),
    );
  });

  test('authority and transport errors disclose no status or raw message', () {
    for (final code in [
      'permission-denied',
      'unauthenticated',
      'unavailable',
    ]) {
      final error = FirebaseFunctionsException(
        code: code,
        message: 'private',
        details: 'closed',
      );
      expect(
        friendRequestDecisionError(error, approving: true),
        'Couldn’t confirm your decision. Check the request and try again.',
      );
    }
  });
}
