import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:natter/friendship/friendship_moment_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natter/friendship/friendship_journey_content.dart';
import 'package:natter/friendship/friendship_stage_icon.dart';

void main() {
  Widget preview({
    String stage = 'growing',
    FriendshipJourneyHistoryStatus status = FriendshipJourneyHistoryStatus.ready,
    List<FriendshipJourneyMoment> moments = const [],
  }) => MaterialApp(home: Scaffold(
    backgroundColor: const Color(0xFF06112E),
    body: FriendshipJourneyContent(
      friendName: 'Champagne',
      currentStage: stage,
      portrait: const Text('C'),
      historyStatus: status,
      moments: moments,
    ),
  ));

  test('meaningful moments use event-specific rather than stage icons', () {
    expect(friendshipJourneyMomentIcon('first_repair_moment'), Icons.healing_rounded);
    expect(friendshipJourneyMomentIcon('reconnected_friendship'), Icons.link_rounded);
    expect(friendshipJourneyMomentIcon('consistent_kindness'), Icons.favorite_rounded);
    expect(friendshipJourneyMomentIcon('friendship_started'), Icons.waving_hand_rounded);
    expect(friendshipJourneyMomentIcon('unknown_legacy_event'), Icons.auto_awesome_rounded);
  });

  test('all known event types map to the eight transparent artwork files', () async {
    const expected = <String, String>{
      'friendship_started': 'beginning',
      'friendship_begun': 'beginning',
      'friendship_growing': 'growth',
      'first_repair_moment': 'repair',
      'recovering_friendship': 'repair',
      'reconnected_friendship': 'reconnect',
      'one_month_together': 'time',
      'consistent_kindness': 'kindness',
      'there_when_it_mattered': 'kindness',
      'growing_trust': 'trust',
      'trusted_friendship': 'trust',
      'friendship_flourishing': 'flourish',
    };
    final paths = <String>{};
    for (final entry in expected.entries) {
      final path = NatterFriendshipMomentArt.assetPath(entry.key);
      expect(path, 'assets/friendship_moments/${entry.value}.png');
      paths.add(path!);
    }
    expect(paths.length, 8);
    for (final path in paths) {
      final bytes = await rootBundle.load(path);
      expect(bytes.getUint32(0), 0x89504e47);
      expect(bytes.getUint32(16), 128);
      expect(bytes.getUint32(20), 128);
      expect(bytes.getUint8(25), 6);
    }
    expect(NatterFriendshipMomentArt.assetPath('unknown_legacy_event'), isNull);
  });

  testWidgets('unknown events retain a neutral fallback', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Center(
      child: NatterFriendshipMomentArt(
        type: 'unknown_legacy_event',
        fallbackIcon: Icons.auto_awesome_rounded,
        fallbackColor: Colors.white,
      ),
    )));
    expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.getSize(find.byType(NatterFriendshipMomentArt)),
        const Size(28, 28));
  });

  test('historical dates remain readable and optional', () {
    final moment = FriendshipJourneyMoment(type: 'first_repair_moment',
      title: 'First repair moment', description: '', date: DateTime(2026, 10, 3));
    expect(moment.dateLabel, '3 Oct 2026');
    expect(const FriendshipJourneyMoment(type: '', title: '', description: '').dateLabel, '');
  });

  testWidgets('repair history does not replace the current growing stage',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(preview(moments: [
      FriendshipJourneyMoment(type: 'first_repair_moment', title: 'First repair moment',
        description: 'This friendship started to repair after a difficult moment.',
        date: DateTime(2026, 10, 3)),
    ]));
    expect(tester.widget<Text>(find.byKey(const ValueKey('journey-current-stage'))).data,
      'Growing friendship');
    final hero = tester.widgetList<NatterFriendshipStageIcon>(
      find.byType(NatterFriendshipStageIcon)).singleWhere((icon) => icon.size == 136);
    expect(hero.stage, 'growing');
    expect(hero.compact, false);
    expect(find.text('First repair moment'), findsOneWidget);
    expect(find.text('3 Oct 2026'), findsOneWidget);
    final eventArt = find.byType(NatterFriendshipMomentArt);
    expect(eventArt, findsOneWidget);
    expect(tester.widget<NatterFriendshipMomentArt>(eventArt).type, 'first_repair_moment');
    expect(tester.getSize(eventArt), const Size(28, 28));
    expect(find.text('A new friendship level was reached'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loading, unavailable and truly empty history are different',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(preview(status: FriendshipJourneyHistoryStatus.loading));
    expect(find.text('Getting your friendship moments ready…'), findsOneWidget);
    expect(find.textContaining('No friendship moments'), findsNothing);
    await tester.pumpWidget(preview(status: FriendshipJourneyHistoryStatus.unavailable));
    expect(find.textContaining('Your moments are unavailable'), findsOneWidget);
    expect(find.textContaining('No friendship moments'), findsNothing);
    await tester.pumpWidget(preview());
    expect(find.textContaining('No friendship moments'), findsOneWidget);
    expect(find.text('Growing friendship'), findsOneWidget);
  });

  testWidgets('timeline symbols are vertically centred on cards of different heights',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(preview(moments: const [
      FriendshipJourneyMoment(type: 'first_repair_moment',
        title: 'First repair moment',
        description: 'This friendship started to repair after a difficult moment. '
          'Taking time to listen and reconnect can help both friends.'),
      FriendshipJourneyMoment(type: 'consistent_kindness',
        title: 'Consistent kindness', description: 'A kind moment.'),
      FriendshipJourneyMoment(type: 'reconnected_friendship',
        title: 'Friendship reconnected', description: ''),
    ]));
    final cards = find.byKey(const ValueKey('journey-moment-card'));
    expect(cards, findsNWidgets(3));
    final symbols = find.byType(NatterFriendshipMomentArt);
    expect(symbols, findsNWidgets(3));
    for (var i = 0; i < 3; i++) {
      expect(tester.getCenter(symbols.at(i)).dy,
          closeTo(tester.getCenter(cards.at(i)).dy, 0.5));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('five full stage symbols fit a narrow child screen', (tester) async {
    tester.view.physicalSize = const Size(320, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(preview(stage: 'flourishing'));
    final path = tester.widgetList<NatterFriendshipStageIcon>(
      find.byType(NatterFriendshipStageIcon)).where((icon) => icon.size == 32);
    expect(path.map((icon) => icon.stage).toList(),
      NatterFriendshipStageIcon.stages);
    expect(path.every((icon) => !icon.compact), true);
    expect(tester.takeException(), isNull);
  });
}
