import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/avatar/avatar_catalogue.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('All six characters and 162 unique selections resolve', () async {
    final catalogue = await NatterAvatarCatalogue.load();
    expect(catalogue.characters.keys.toSet(),
      {'brim', 'zeev', 'lumo', 'pixl', 'miri', 'croft'});
    final paths = <String>{};
    for (final character in catalogue.characters.values) {
      expect(character.selections.length, 27);
      expect(catalogue.assetFor(character.defaultSelection), isNotNull);
      for (final selection in character.selections) {
        final path = catalogue.assetFor(selection);
        expect(path, isNotNull);
        expect(paths.add(path!), isTrue);
      }
    }
    expect(paths.length, 162);
    expect(catalogue.assetFor(catalogue.characters['brim']!.defaultSelection),
      endsWith('brim_v1_violet_gentle_none.webp'));
    expect(catalogue.assetFor(const NatterAvatarSelection(
      character: 'unknown', colourway: 'blue')), isNull);
    expect(catalogue.assetFor(const NatterAvatarSelection(
      character: 'brim', colourway: 'unknown')), isNull);
  });

  test('All 162 choices round-trip as versioned account identifiers', () async {
    final catalogue = await NatterAvatarCatalogue.load();
    for (final character in catalogue.characters.values) {
      for (final selection in character.selections) {
        final payload = catalogue.encodeSelection(selection);
        expect(payload.keys.toSet(),
            {'version', 'character', 'colourway', 'expression', 'accessory'});
        expect(catalogue.decodeSelection(payload), selection);
      }
    }
    final valid = catalogue.encodeSelection(
      catalogue.characters['croft']!.defaultSelection);
    for (final invalid in [
      null, 'owl', <String, Object>{},
      {...valid, 'version': 2},
      {...valid, 'character': 'unknown'},
      {...valid, 'colourway': 'blue'},
      {...valid, 'expression': 'unknown'},
      {...valid, 'accessory': 'unknown'},
      {...valid, 'imageUrl': 'https://example.invalid'},
    ]) {
      expect(catalogue.decodeSelection(invalid), isNull);
    }
    expect(() => catalogue.encodeSelection(const NatterAvatarSelection(
      character: 'unknown', colourway: 'blue')), throwsArgumentError);
  });

  test('Every bundled artwork decodes to 512 by 512', () async {
    final catalogue = await NatterAvatarCatalogue.load();
    for (final character in catalogue.characters.values) {
      for (final path in character.assets.values) {
        final data = await rootBundle.load(path);
        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        try {
          final frame = await codec.getNextFrame();
          try {
            expect(frame.image.width, 512, reason: path);
            expect(frame.image.height, 512, reason: path);
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('Rejects unexpected artwork paths and missing selections', () async {
    final original = await rootBundle.loadString(avatarManifestPath);
    final bad = jsonDecode(original) as Map<String, dynamic>;
    final assets = bad['characters']['brim']['assets'] as Map<String, dynamic>;
    assets['violet_friendly_none'] = 'assets/other.webp';
    expect(() => NatterAvatarCatalogue.parse(jsonEncode(bad)), throwsFormatException);
    assets.remove('violet_friendly_none');
    expect(() => NatterAvatarCatalogue.parse(jsonEncode(bad)), throwsFormatException);
  });
}
