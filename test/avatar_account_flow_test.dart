import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/avatar/avatar_catalogue.dart';
import '../lib/avatar/avatar_creator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Account flow keeps draft on save failure and retries explicitly',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final catalogue = (await tester.runAsync(() => NatterAvatarCatalogue.load()))!;
    final initial = catalogue.characters['miri']!.defaultSelection;
    var attempts = 0;
    NatterAvatarSelection? saved;

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
      builder: (context) => TextButton(
        onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute(
          builder: (_) => NatterAvatarAccountFlow(
            catalogue: catalogue,
            initialSelection: initial,
            onSave: (choice) async {
              attempts++;
              if (attempts == 1) throw StateError('Connection unavailable');
              saved = choice;
            },
          ),
        )),
        child: const Text('Edit'),
      ),
    ))));
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap(find.text('Continue'));
    await tap(find.byKey(const ValueKey('option-lilac')));
    await tap(find.text('Continue'));
    await tap(find.byKey(const ValueKey('option-cheeky')));
    await tap(find.text('Continue'));
    await tap(find.byKey(const ValueKey('option-scarf')));
    await tap(find.text('Continue'));
    expect(find.text('This is me'), findsOneWidget);
    expect(attempts, 0);
    await tap(find.text('That’s me!'));
    expect(attempts, 1);
    expect(saved, isNull);
    expect(find.text('This is me'), findsOneWidget);
    expect(find.text('That’s me!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tap(find.text('That’s me!'));
    expect(attempts, 2);
    expect(saved, const NatterAvatarSelection(
      character: 'miri', colourway: 'lilac',
      expression: NatterAvatarExpression.cheeky,
      accessory: NatterAvatarAccessory.scarf,
    ));
    expect(find.text('Edit'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
