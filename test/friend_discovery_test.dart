import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natter/friendship/friend_discovery.dart';
import 'package:natter/main.dart'
    show AppState, AppStateScope, ChatsScreen, ChildSession;

class _Child extends Fake implements User {
  @override
  String get uid => 'synthetic-child';
}

// No Firebase initialization, SDK calls, local preferences or chat subscriptions.
class _State extends AppState {
  final result = Completer<String>();
  final codes = <String>[];
  @override
  String get effectiveChildName => childSession?.childName ?? 'Sam';
  @override
  User currentAuthUser() => _Child();
  @override
  ChildSession? childSession = const ChildSession(
    parentId: 'parent',
    childId: 'child',
    childName: 'Sam',
    childAvatar: 'owl',
  );
  @override
  Future<String> createFriendRequestViaFunction({
    required String targetFriendCode,
  }) {
    codes.add(targetFriendCode);
    return result.future;
  }

  Completer<void>? pendingSave;
  int saveAttempts = 0;

  @override
  Future<void> saveChildOnboardingState() async {
    saveAttempts++;
    await pendingSave?.future;
  }
}

Future<_State> _openDialog(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final state = _State();
  addTearDown(state.dispose);
  await tester.pumpWidget(
    AppStateScope(
      notifier: state,
      child: const MaterialApp(home: ChatsScreen()),
    ),
  );
  await tester.tap(find.text('Add Friend'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.enterText(find.byType(TextField).first, 'abc');
  await tester.enterText(find.byType(TextField).last, '1234');
  await tester.pump();
  expect(state.codes, isEmpty);
  expect(find.textContaining('Alex'), findsNothing);
  await tester.tap(find.text('Request'));
  await tester.pump();
  expect(state.codes, ['ABC-1234']);
  expect(find.textContaining('Alex'), findsNothing);
  return state;
}

Future<void> _finish(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  test(
    'new codes and legacy input retain the three-letter four-digit format',
    () {
      for (var i = 0; i < 50; i++) {
        expect(
          generateChildFriendCode(),
          matches(RegExp(r'^[A-Z]{3}-[1-9][0-9]{3}$')),
        );
      }
      expect(normaliseFriendCode(' nAt-1234 '), 'NAT-1234');
      for (final input in ['', 'ABC1234', 'AB-1234', 'ABC-12345', 'ABC/1234']) {
        expect(normaliseFriendCode(input), isNull);
      }
    },
  );

  test('confirmation requires success and a non-empty name', () {
    expect(
      confirmedFriendName({'ok': true, 'recipientChildName': ' Alex '}),
      'Alex',
    );
    for (final data in <Map<String, dynamic>>[
      {'ok': false, 'recipientChildName': 'Alex'},
      {'ok': true},
      {'ok': true, 'recipientChildName': ' '},
    ]) {
      expect(() => confirmedFriendName(data), throwsFormatException);
    }
  });

  test(
    'collision retries both indexes and returns only the committed codes',
    () async {
      var attempts = 0;
      String? committed;
      final codes = await provisionChildCodes(
        generateAccess: () => 'code-${++attempts}',
        tryCreate: (access, friend) async {
          if (attempts == 1) return false;
          committed = friend;
          return true;
        },
      );
      expect(codes, (access: 'code-2', friend: committed));
    },
  );

  test(
    'definitive retries are bounded and ambiguous writes never auto-retry',
    () async {
      var attempts = 0;
      await expectLater(
        provisionChildCodes(
          generateAccess: () => 'CODE',
          tryCreate: (_, _) async {
            attempts++;
            return false;
          },
        ),
        throwsStateError,
      );
      expect(attempts, 3);
      attempts = 0;
      await expectLater(
        provisionChildCodes(
          generateAccess: () => 'CODE',
          tryCreate: (_, _) async {
            attempts++;
            throw TimeoutException('unknown');
          },
        ),
        throwsA(isA<TimeoutException>()),
      );
      expect(attempts, 1);
    },
  );

  testWidgets(
    'Add Friend shows a name only after success and advances onboarding',
    (tester) async {
      final state = await _openDialog(tester);
      state.result.complete('Alex');
      await _finish(tester);
      expect(find.text('Request sent to Alex'), findsOneWidget);
      expect(state.hasSeenAddFriendSuccess, isTrue);
      expect(state.onboardingStep, 4);
    },
  );

  for (final switchChild in [false, true]) {
    testWidgets(
      switchChild
          ? 'a failed onboarding save cannot expose confirmation after a child switch'
          : 'a failed onboarding save preserves named confirmation without resending',
      (tester) async {
        final state = await _openDialog(tester);
        final save = Completer<void>();
        state.pendingSave = save;
        state.result.complete('Alex');
        await tester.pump();
        expect(state.saveAttempts, 1);
        expect(state.hasSeenAddFriendSuccess, isTrue);
        expect(state.onboardingStep, 4);
        if (switchChild) {
          state.childSession = state.childSession!.copyWith(childId: 'sibling');
        }
        save.completeError(StateError('private storage detail'));
        await _finish(tester);

        expect(tester.takeException(), isNull);
        expect(state.codes, ['ABC-1234']);
        expect(state.saveAttempts, 1);
        expect(find.textContaining('private storage detail'), findsNothing);
        expect(find.text('Request not sent'), findsNothing);
        if (switchChild) {
          expect(find.textContaining('Alex'), findsNothing);
        } else {
          expect(find.text('Request sent to Alex'), findsOneWidget);
          expect(state.hasSeenAddFriendSuccess, isTrue);
          expect(state.onboardingStep, 4);
        }
      },
    );
  }

  for (final (code, details, title) in [
    ('not-found', null, 'Code not recognised'),
    ('already-exists', 'pending', 'Already waiting'),
    ('already-exists', 'connected', 'Already connected'),
    ('failed-precondition', 'self', 'That code is yours'),
    ('resource-exhausted', null, 'Let’s take a break'),
  ]) {
    testWidgets(
      'Add Friend shows $title without an identity or onboarding success',
      (tester) async {
        final state = await _openDialog(tester);
        state.result.completeError(
          FirebaseFunctionsException(
            code: code,
            details: details,
            message: 'Alex',
          ),
        );
        await _finish(tester);
        expect(find.text(title), findsOneWidget);
        expect(find.textContaining('Alex'), findsNothing);
        expect(state.hasSeenAddFriendSuccess, isFalse);
      },
    );
  }

  testWidgets(
    'switching child suppresses late confirmation and onboarding changes',
    (tester) async {
      final state = await _openDialog(tester);
      state.childSession = null;
      state.result.complete('Alex');
      await _finish(tester);
      expect(find.textContaining('Alex'), findsNothing);
      expect(state.hasSeenAddFriendSuccess, isFalse);
    },
  );
}
