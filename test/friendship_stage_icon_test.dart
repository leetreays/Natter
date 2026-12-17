import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natter/friendship/friendship_stage_icon.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all five stages map to matching compact and full artwork', () async {
    for (final stage in NatterFriendshipStageIcon.stages) {
      for (final compact in [true, false]) {
        final path = NatterFriendshipStageIcon.assetPath(stage, compact: compact);
        expect(path, 'assets/friendship_stages/$stage${compact ? '_compact' : ''}.png');
        final bytes = await rootBundle.load(path);
        expect(bytes.lengthInBytes, greaterThan(100));
        expect(bytes.getUint32(0), 0x89504e47); // PNG signature
        expect(bytes.getUint32(16), compact ? 96 : 512); // IHDR width
        expect(bytes.getUint32(20), compact ? 96 : 512); // IHDR height
        expect(bytes.getUint8(25), 6); // RGBA PNG
      }
    }
  });

  test('unknown stage retains safe legacy seedling fallback', () {
    expect(NatterFriendshipStageIcon.normalise('unknown'), 'seedling');
    expect(NatterFriendshipStageIcon.labelFor('trusted'), 'Trusted friendship');
  });

  testWidgets('compact icon uses 24 logical px and correct asset', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Center(child: NatterFriendshipStageIcon(stage: 'growing')),
    ));
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.width, 24);
    expect(image.height, 24);
    expect(image.semanticLabel, 'Growing friendship');
    expect((image.image as AssetImage).assetName,
        'assets/friendship_stages/growing_compact.png');
    expect(tester.getSize(find.byType(Image)), const Size(24, 24));
  });

  testWidgets('full variant uses the same stage at caller-selected size', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Center(child: NatterFriendshipStageIcon(
        stage: 'flourishing', compact: false, size: 108,
      )),
    ));
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName,
        'assets/friendship_stages/flourishing.png');
    expect(tester.getSize(find.byType(Image)), const Size(108, 108));
  });
}
