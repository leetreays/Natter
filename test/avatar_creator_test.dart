import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/avatar/avatar_catalogue.dart';
import '../lib/avatar/avatar_creator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late NatterAvatarCatalogue catalogue;
  setUpAll(() async {
    catalogue = await NatterAvatarCatalogue.load();
  });

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester,
    ValueChanged<NatterAvatarSelection?> onResult, {
    NatterAvatarSelection? initial,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Builder(builder: (context) => Center(
        child: TextButton(
          onPressed: () async => onResult(await openNatterAvatarCreator(
            context, catalogue: catalogue, initialSelection: initial,
          )),
          child: const Text('Open creator'),
        ),
      ))),
    ));
    await tester.tap(find.text('Open creator'));
    await tester.pumpAndSettle();
  }

  testWidgets('Five screens, back retains draft, confirmation returns selection',
      (tester) async {
    NatterAvatarSelection? result;
    var completed = false;
    await open(tester, (value) {
      result = value;
      completed = true;
    });
    expect(find.text('Choose your character'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull);
    await tapVisible(tester, find.byKey(const ValueKey('character-croft')));
    await tapVisible(tester, find.text('Continue'));
    expect(find.text('Make it yours'), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('option-lantern')));
    await tapVisible(tester, find.text('Continue'));
    expect(find.text('Give it some character'), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('option-cheeky')));
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Make it yours'), findsOneWidget);
    await tapVisible(tester, find.text('Continue'));
    await tapVisible(tester, find.text('Continue'));
    expect(find.text('Add a finishing touch'), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('option-satchel')));
    await tapVisible(tester, find.text('Continue'));
    expect(find.text('This is me'), findsOneWidget);
    expect(find.text('Behind every character is a real person.'), findsOneWidget);
    expect(completed, isFalse);
    await tapVisible(tester, find.text('That’s me!'));
    expect(completed, isTrue);
    expect(result, const NatterAvatarSelection(
      character: 'croft', colourway: 'lantern',
      expression: NatterAvatarExpression.cheeky,
      accessory: NatterAvatarAccessory.satchel,
    ));
    expect(find.text('Open creator'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Closing an existing identity draft returns null', (tester) async {
    final original = catalogue.characters['miri']!.defaultSelection;
    var completed = false;
    NatterAvatarSelection? result = original;
    await open(tester, (value) {
      completed = true;
      result = value;
    }, initial: original);
    await tapVisible(tester, find.byKey(const ValueKey('character-brim')));
    await tapVisible(tester, find.text('Continue'));
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close creator'));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(result, isNull);
    expect(original.character, 'miri');
    expect(tester.takeException(), isNull);
  });
}
