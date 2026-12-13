import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natter/avatar/zeev_lab_main.dart';

void main() {
  testWidgets('Zeev lab displays the Blue Friendly default without persistence', (
    tester,
  ) async {
    await tester.pumpWidget(const ZeevPrototypeApp());

    expect(find.text('Make Zeev your own'), findsOneWidget);
    expect(find.byKey(const Key('zeev-hero-preview')), findsOneWidget);
    expect(find.byKey(const Key('zeev-chat-preview')), findsOneWidget);
    expect(find.byType(AnimatedSwitcher), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const Key('zeev-state-key')),
      180,
    );
    expect(find.text('zeev_v3_blue_friendly_none'), findsOneWidget);
    expect(find.text('Preview only — not saved'), findsOneWidget);
  });

  testWidgets('Zeev expressions and accessories switch without image crossfades', (
    tester,
  ) async {
    await tester.pumpWidget(const ZeevPrototypeApp());

    // The footer's SelectableText can introduce its own Scrollable.
    // Always drive the outer lab list, not a nested text scrollable.
    final labList = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    ).first;

    Future<void> reveal(Finder target, double delta) async {
      await tester.scrollUntilVisible(target, delta, scrollable: labList);
      // scrollUntilVisible can finish before the new layout is rendered.
      await tester.pump();
      await Scrollable.ensureVisible(
        tester.element(target),
        alignment: 0.5,
        duration: Duration.zero,
      );
      await tester.pump();
      expect(target.hitTestable(), findsOneWidget,
          reason: 'The control must be visible before interacting: $target');
    }

    Future<void> choose(String key, double delta) async {
      final target = find.byKey(Key(key));
      await reveal(target, delta);
      await tester.tap(target.hitTestable());
      await tester.pump();
    }

    final stateKey = find.byKey(const Key('zeev-state-key'));
    await choose('zeev-expression-playful', 150);
    await choose('zeev-accessory-scarf', 150);
    await reveal(stateKey, 150);
    expect(find.text('zeev_v3_blue_playful_scarf'), findsOneWidget);
    expect(find.byType(AnimatedSwitcher), findsNothing);

    // Return towards the expression controls after inspecting the footer.
    await choose('zeev-expression-cheeky', -150);
    await choose('zeev-accessory-satchel', 150);
    await reveal(stateKey, 150);
    expect(find.text('zeev_v3_blue_cheeky_satchel'), findsOneWidget);
    expect(find.byType(AnimatedSwitcher), findsNothing);
  });

  testWidgets('both Zeev artwork previews switch as complete images', (
    tester,
  ) async {
    Widget previews(String artworkKey) => MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            ZeevArtPreview(artworkKey: artworkKey),
            ZeevArtPreview(artworkKey: artworkKey, compact: true),
          ],
        ),
      ),
    );
    await tester.pumpWidget(previews('zeev_v3_blue_friendly_none'));
    expect(find.byType(AnimatedSwitcher), findsNothing);
    expect(
      find.byKey(const ValueKey('zeev_v3_blue_friendly_none')),
      findsNWidgets(2),
    );

    await tester.pumpWidget(previews('zeev_v3_blue_cheeky_satchel'));
    expect(find.byType(AnimatedSwitcher), findsNothing);
    expect(
      find.byKey(const ValueKey('zeev_v3_blue_friendly_none')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('zeev_v3_blue_cheeky_satchel')),
      findsNWidgets(2),
    );
  });

  testWidgets('all nine Blue Zeev WebPs are included in Flutter bundle', (
    tester,
  ) async {
    var count = 0;
    for (final face in ZeevExpression.values) {
      for (final accessory in ZeevAccessory.values) {
        final path =
            'assets/avatar_prototype/zeev_v3_blue_${face.name}_${accessory.name}.webp';
        final ByteData data = await rootBundle.load(path);
        expect(data.lengthInBytes, greaterThan(1000), reason: path);
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        expect(
          String.fromCharCodes(bytes.sublist(0, 4)),
          'RIFF',
          reason: path,
        );
        expect(
          String.fromCharCodes(bytes.sublist(8, 12)),
          'WEBP',
          reason: path,
        );
        count++;
      }
    }
    expect(count, 9);
  });
}
