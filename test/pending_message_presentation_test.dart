import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natter/messaging/pending_message_presentation.dart';

void main() {
  test('pending status belongs only to the sender of an unacknowledged write', () {
    for (final fromMe in [false, true]) {
      for (final pending in [false, true]) {
        expect(
          showPendingMessageStatus(fromMe: fromMe, hasPendingWrites: pending),
          fromMe && pending,
        );
      }
    }
  });

  test('only the exact submitted draft revision may be cleared', () {
    const submitted = SubmittedMessageDraft(
      messageId: 'local-message-id', text: 'Hello', revision: 4,
    );
    expect(submitted.messageId, 'local-message-id');
    expect(submitted.matches(' Hello ', 4), isTrue);
    expect(submitted.matches('New draft', 4), isFalse);
    expect(submitted.matches('Hello', 5), isFalse);
    expect(submitted.matches('', 4), isFalse);
  });

  testWidgets('pending status disappears on acknowledgement without changing bubble',
      (tester) async {
    Widget preview(bool pending, {bool fromMe = true}) => MaterialApp(
      home: Scaffold(body: Column(children: [
        const Text('Hello', key: ValueKey('message-id')),
        if (showPendingMessageStatus(fromMe: fromMe, hasPendingWrites: pending))
          const NatterPendingMessageStatus(),
      ])),
    );
    await tester.pumpWidget(preview(true));
    expect(find.text('Waiting to send'), findsOneWidget);
    expect(find.text('Hello'), findsOneWidget);
    await tester.pumpWidget(preview(false));
    expect(find.text('Waiting to send'), findsNothing);
    expect(find.byKey(const ValueKey('message-id')), findsOneWidget);
    await tester.pumpWidget(preview(true, fromMe: false));
    expect(find.text('Waiting to send'), findsNothing);
  });

  testWidgets('retained draft notice fits a compact composer', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Center(
      child: SizedBox(width: 180, child: NatterRetainedDraftNotice()),
    ))));
    expect(find.text('Sending… Your draft is kept until confirmed.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
