import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natter/friendship/parent_friendship_repository.dart';

class _Repository extends ParentFriendshipRepository {
  String? account = 'parent';
  final changes = StreamController<String?>.broadcast();
  final calls = <Map<String, String>>[];
  final responses = <Map>[];

  @override
  String? get parentId => account;
  @override
  Stream<String?> get accounts => changes.stream;
  @override
  Future<Map> request(String name, Map<String, String> args) async {
    calls.add({'name': name, ...args});
    return responses.removeAt(0);
  }
}

void main() {
  late _Repository repo;
  setUp(() => repo = _Repository());
  tearDown(() => repo.changes.close());

  test(
    'list pages keep previous rows and send only the selected child and cursor',
    () async {
      repo.responses.addAll([
        {
          'items': [
            {'friendshipId': 'a_b', 'stage': 'seedling', 'friendName': 'B'},
          ],
          'next': 'a_b',
        },
        {
          'items': [
            {'friendshipId': 'a_c', 'stage': 'trusted', 'friendName': 'C'},
          ],
          'next': null,
        },
      ]);
      final page = await repo.list('a', null);
      final all = await repo.list('a', page);
      expect(all.items.map((row) => row.friendName), ['B', 'C']);
      expect(all.next, isNull);
      expect(repo.calls, [
        {'name': 'getParentFriendships', 'childId': 'a'},
        {'name': 'getParentFriendships', 'childId': 'a', 'after': 'a_b'},
      ]);
    },
  );

  test(
    'detail retains type and historical date, never stored wording',
    () async {
      repo.responses.add({
        'names': ['A', 'B'],
        'stage': 'growing',
        'moments': [
          {'type': 'first_repair_moment', 'dateMs': 5000, 'title': 'untrusted'},
        ],
      });
      final detail = await repo.journey('a', 'a_b');
      expect(detail.title, 'A & B');
      expect(detail.moments.single, (
        type: 'first_repair_moment',
        date: DateTime.fromMillisecondsSinceEpoch(5000),
      ));
      expect(repo.calls.single, {
        'name': 'getParentFriendshipJourney',
        'childId': 'a',
        'friendshipId': 'a_b',
      });
    },
  );

  Widget screen(String childId, Future<String> Function() load) => MaterialApp(
    home: Scaffold(
      body: ParentRelationshipLoader<String>(
        repository: repo,
        childId: childId,
        load: (_) => load(),
        builder: (context, value) => Text(value),
      ),
    ),
  );

  testWidgets('failure is retryable and distinct from genuine empty results', (
    tester,
  ) async {
    var count = 0;
    await tester.pumpWidget(
      screen('a', () async {
        if (++count == 1) throw StateError('sensitive');
        return 'empty';
      }),
    );
    await tester.pump();
    expect(find.text('empty'), findsNothing);
    expect(find.textContaining('sensitive'), findsNothing);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('empty'), findsOneWidget);
  });

  testWidgets('return, resume and approval invalidate earlier results', (
    tester,
  ) async {
    var count = 0;
    await tester.pumpWidget(screen('a', () async => 'snapshot ${++count}'));
    await tester.pump();
    expect(find.text('snapshot 1'), findsOneWidget);
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(
      nav.push<void>(MaterialPageRoute(builder: (_) => const Scaffold())),
    );
    await tester.pumpAndSettle();
    nav.pop();
    await tester.pumpAndSettle();
    expect(find.text('snapshot 2'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('snapshot 2'), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('snapshot 3'), findsOneWidget);
    ParentFriendshipRepository.approvals.value++;
    await tester.pumpAndSettle();
    expect(find.text('snapshot 4'), findsOneWidget);
  });

  testWidgets(
    'child and account changes clear results and reject late replies',
    (tester) async {
      final old = Completer<String>();
      await tester.pumpWidget(screen('a', () => old.future));
      await tester.pumpWidget(screen('b', () async => 'second'));
      await tester.pump();
      old.complete('first');
      await tester.pump();
      expect(find.text('first'), findsNothing);
      expect(find.text('second'), findsOneWidget);
      final pending = Completer<String>();
      await tester.pumpWidget(screen('a', () => pending.future));
      expect(find.text('second'), findsNothing);
      repo.account = 'another';
      repo.changes.add(repo.account);
      await tester.pump();
      pending.complete('late');
      await tester.pumpAndSettle();
      expect(find.text('late'), findsNothing);
      expect(find.textContaining('unavailable'), findsOneWidget);
    },
  );
}
