import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/avatar/avatar_art.dart';
import '../lib/avatar/avatar_catalogue.dart';
import '../lib/avatar/own_avatar_identity.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late NatterAvatarCatalogue catalogue;
  setUpAll(() async {
    catalogue = await NatterAvatarCatalogue.load();
  });

  testWidgets('Saved family portraits render the correct child choices independently',
      (tester) async {
    final ready = Future.value(catalogue);
    final miri = catalogue.characters['miri']!.defaultSelection.copyWith(
      colourway: 'lilac',
      expression: NatterAvatarExpression.cheeky,
      accessory: NatterAvatarAccessory.scarf,
    );
    final croft = catalogue.characters['croft']!.defaultSelection;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Row(children: [
          NatterSavedAvatarPortrait(
            key: const ValueKey('first-child'),
            selectionData: catalogue.encodeSelection(miri),
            catalogueFuture: ready,
            fallback: const Text('First fallback'),
          ),
          NatterSavedAvatarPortrait(
            key: const ValueKey('second-child'),
            selectionData: catalogue.encodeSelection(croft),
            catalogueFuture: ready,
            fallback: const Text('Second fallback'),
          ),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    final portraits = tester.widgetList<NatterAvatarArt>(
      find.byType(NatterAvatarArt),
    ).toList();
    expect(portraits.map((portrait) => portrait.selection), [miri, croft]);
    expect(portraits.every((portrait) => portrait.compact && portrait.size == 48),
      isTrue);
    expect(find.text('First fallback'), findsNothing);
    expect(find.text('Second fallback'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Changing a saved selection replaces the old portrait; legacy and malformed data fall back',
      (tester) async {
    final ready = Future.value(catalogue);
    Future<void> show(Object? data) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: NatterSavedAvatarPortrait(
          key: const ValueKey('child'),
          selectionData: data,
          catalogueFuture: ready,
          fallback: const Icon(Icons.star_rounded),
        )),
      ));
      await tester.pumpAndSettle();
    }
    final original = catalogue.characters['brim']!.defaultSelection;
    final changed = original.copyWith(colourway: 'mint',
      accessory: NatterAvatarAccessory.satchel);
    await show(catalogue.encodeSelection(original));
    expect(tester.widget<NatterAvatarArt>(find.byType(NatterAvatarArt)).selection,
      original);
    await show(catalogue.encodeSelection(changed));
    expect(tester.widget<NatterAvatarArt>(find.byType(NatterAvatarArt)).selection,
      changed);
    for (final invalid in [
      null,
      'owl',
      {...catalogue.encodeSelection(changed), 'colourway': 'unknown'},
      {...catalogue.encodeSelection(changed), 'version': 2},
    ]) {
      await show(invalid);
      expect(find.byType(NatterAvatarArt), findsNothing);
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
