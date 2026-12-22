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
    expect(find.text('Waiting to send'), findsNothing);
    await tester.pump(natterMessageStatusDelay);
    expect(find.text('Waiting to send'), findsOneWidget);
    expect(find.text('Hello'), findsOneWidget);
    await tester.pumpWidget(preview(false));
    expect(find.text('Waiting to send'), findsNothing);
    expect(find.byKey(const ValueKey('message-id')), findsOneWidget);
    await tester.pumpWidget(preview(true, fromMe: false));
    expect(find.text('Waiting to send'), findsNothing);
  });

  testWidgets('quick acknowledgement never flashes the pending label',
      (tester) async {
    Widget preview(bool pending) => MaterialApp(home: Scaffold(
      body: pending ? const NatterPendingMessageStatus() : const SizedBox(),
    ));
    await tester.pumpWidget(preview(true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Waiting to send'), findsNothing);
    await tester.pumpWidget(preview(false));
    await tester.pump(natterMessageStatusDelay);
    expect(find.text('Waiting to send'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('non-durable waiting warning uses its actual label', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: NatterPendingMessageStatus(label: 'Keep Natter open until this sends.'),
    )));
    await tester.pump(natterMessageStatusDelay);
    expect(find.text('Keep Natter open until this sends.'), findsOneWidget);
    expect(find.text('Waiting to send'), findsNothing);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: NatterPendingMessageStatus(label: 'Waiting to send — keep Natter open.'),
    )));
    expect(find.text('Waiting to send — keep Natter open.'), findsOneWidget);
  });

  testWidgets('clearing and recovering submitted text preserves field focus',
      (tester) async {
    final controller = TextEditingController(text: 'Hello');
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: TextField(controller: controller, focusNode: focus),
    )));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    const submitted = SubmittedMessageDraft(
      messageId: 'local-id', text: 'Hello', revision: 1,
    );
    expect(submitted.clearIfCurrent(controller, 1), isTrue);
    await tester.pump();
    expect(controller.text, '');
    expect(focus.hasFocus, isTrue);
    expect(submitted.restoreIfEmpty(controller), isTrue);
    await tester.pump();
    expect(controller.text, 'Hello');
    expect(focus.hasFocus, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  test('recovery never replaces an existing newer draft', () {
    final controller = TextEditingController(text: 'New draft');
    addTearDown(controller.dispose);
    const submitted = SubmittedMessageDraft(
      messageId: 'local-id', text: 'Hello', revision: 1,
    );
    expect(submitted.clearIfCurrent(controller, 2), isFalse);
    expect(submitted.restoreIfEmpty(controller), isFalse);
    expect(controller.text, 'New draft');
  });
}
