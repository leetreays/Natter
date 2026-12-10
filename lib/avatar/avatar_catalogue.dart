import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const avatarAssetDirectory = 'assets/avatar_prototype/';
const avatarManifestPath = '${avatarAssetDirectory}avatar_manifest.json';

enum NatterAvatarExpression { friendly, playful, cheeky }
enum NatterAvatarAccessory { none, scarf, satchel }

@immutable
class NatterAvatarSelection {
  const NatterAvatarSelection({
    required this.character,
    required this.colourway,
    this.expression = NatterAvatarExpression.friendly,
    this.accessory = NatterAvatarAccessory.none,
  });

  final String character;
  final String colourway;
  final NatterAvatarExpression expression;
  final NatterAvatarAccessory accessory;

  String get key => '${colourway}_${expression.name}_${accessory.name}';

  NatterAvatarSelection copyWith({
    String? colourway,
    NatterAvatarExpression? expression,
    NatterAvatarAccessory? accessory,
  }) => NatterAvatarSelection(
    character: character,
    colourway: colourway ?? this.colourway,
    expression: expression ?? this.expression,
    accessory: accessory ?? this.accessory,
  );

  @override
  bool operator ==(Object other) =>
      other is NatterAvatarSelection &&
      other.character == character &&
      other.colourway == colourway &&
      other.expression == expression &&
      other.accessory == accessory;

  @override
  int get hashCode => Object.hash(character, colourway, expression, accessory);
}

@immutable
class NatterAvatarColour {
  const NatterAvatarColour(this.id, this.label, this.argb);
  final String id;
  final String label;
  final int argb;
}

@immutable
class NatterAvatarCrop {
  const NatterAvatarCrop(this.scale, this.left, this.top);
  final double scale;
  final double left;
  final double top;
}

@immutable
class NatterAvatarCharacter {
  NatterAvatarCharacter._({
    required this.id,
    required this.name,
    required this.defaultColour,
    required List<NatterAvatarColour> colours,
    required this.crop,
    required Map<String, String> assets,
  }) : colours = List.unmodifiable(colours),
       assets = Map.unmodifiable(assets);

  final String id;
  final String name;
  final String defaultColour;
  final List<NatterAvatarColour> colours;
  final NatterAvatarCrop crop;
  final Map<String, String> assets;

  NatterAvatarSelection get defaultSelection =>
      NatterAvatarSelection(character: id, colourway: defaultColour);

  Iterable<NatterAvatarSelection> get selections sync* {
    for (final colour in colours) {
      for (final expression in NatterAvatarExpression.values) {
        for (final accessory in NatterAvatarAccessory.values) {
          yield NatterAvatarSelection(
            character: id,
            colourway: colour.id,
            expression: expression,
            accessory: accessory,
          );
        }
      }
    }
  }
}

/// Local bundled artwork only. No Firebase or user-profile access.
/// The approved export manifest is the source of paths and portrait crops.
class NatterAvatarCatalogue {
  NatterAvatarCatalogue._(Map<String, NatterAvatarCharacter> characters)
      : characters = Map.unmodifiable(characters);

  final Map<String, NatterAvatarCharacter> characters;

  static const _prefixes = {
    'brim': 'brim_v1',
    'zeev': 'zeev_v3',
    'lumo': 'lumo_v6',
    'pixl': 'pixl_v10',
    'miri': 'miri_v4',
    'croft': 'croft_v4',
  };
  static const _colourIds = {
    'brim': ['violet', 'blue', 'mint'],
    'zeev': ['blue', 'emerald', 'coral'],
    'lumo': ['sapphire', 'amethyst', 'amber'],
    'pixl': ['moongold', 'rosewood', 'midnight'],
    'miri': ['blush', 'lilac', 'apricot'],
    'croft': ['moss', 'earth', 'lantern'],
  };

  static Future<NatterAvatarCatalogue> load({AssetBundle? bundle}) async =>
      NatterAvatarCatalogue.parse(
        await (bundle ?? rootBundle).loadString(avatarManifestPath),
      );

  static NatterAvatarCatalogue parse(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic> ||
        decoded['schemaVersion'] != 1 ||
        decoded['artworkCount'] != 162) {
      throw const FormatException('Invalid avatar manifest version or count');
    }
    final records = _object(decoded['characters']);
    if (records.length != _prefixes.length) {
      throw const FormatException('Incorrect avatar roster');
    }
    final characters = <String, NatterAvatarCharacter>{};
    final paths = <String>{};
    for (final id in _prefixes.keys) {
      final record = _object(records[id]);
      final name = record['name'];
      final expected = _colourIds[id]!;
      final rawColours = record['colours'];
      if (name is! String || name.toLowerCase() != id ||
          record['defaultColour'] != expected.first ||
          rawColours is! List || rawColours.length != expected.length) {
        throw FormatException('Invalid character: $id');
      }
      final colours = <NatterAvatarColour>[];
      for (var i = 0; i < expected.length; i++) {
        final raw = _object(rawColours[i]);
        final label = raw['label'];
        final swatch = raw['swatch'];
        if (raw['id'] != expected[i] || label is! String ||
            label.trim().isEmpty || swatch is! String ||
            !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(swatch)) {
          throw FormatException('Invalid colour: $id');
        }
        colours.add(NatterAvatarColour(
          expected[i], label, 0xff000000 | int.parse(swatch.substring(1), radix: 16),
        ));
      }
      final rawCrop = _object(record['portrait']);
      final crop = NatterAvatarCrop(
        _number(rawCrop['scale'], 1, 3),
        _number(rawCrop['left'], -2, 0),
        _number(rawCrop['top'], -2, 0),
      );
      final rawAssets = _object(record['assets']);
      if (rawAssets.length != 27) {
        throw FormatException('Incomplete artwork: $id');
      }
      final assets = <String, String>{};
      for (final colour in colours) {
        for (final expression in NatterAvatarExpression.values) {
          for (final accessory in NatterAvatarAccessory.values) {
            final key = '${colour.id}_${expression.name}_${accessory.name}';
            final face = id == 'brim' &&
                expression == NatterAvatarExpression.friendly
                ? 'gentle' : expression.name;
            final stem = '$avatarAssetDirectory${_prefixes[id]}_${colour.id}_${face}_${accessory.name}';
            final path = rawAssets[key];
            if (path is! String ||
                (path != '$stem.webp' && (id == 'brim' || path != '$stem.png')) ||
                !paths.add(path)) {
              throw FormatException('Invalid artwork path: $id/$key');
            }
            assets[key] = path;
          }
        }
      }
      characters[id] = NatterAvatarCharacter._(
        id: id, name: name, defaultColour: expected.first,
        colours: colours, crop: crop, assets: assets,
      );
    }
    return NatterAvatarCatalogue._(characters);
  }

  NatterAvatarCharacter? characterFor(NatterAvatarSelection selection) =>
      characters[selection.character];

  /// Unknown selections deliberately return null, never another child's avatar.
  String? assetFor(NatterAvatarSelection selection) =>
      characterFor(selection)?.assets[selection.key];

  /// Account data contains stable choices only, never image paths or URLs.
  Map<String, Object> encodeSelection(NatterAvatarSelection selection) {
    if (assetFor(selection) == null) {
      throw ArgumentError('Unknown avatar selection');
    }
    return {
      'version': 1,
      'character': selection.character,
      'colourway': selection.colourway,
      'expression': selection.expression.name,
      'accessory': selection.accessory.name,
    };
  }

  /// Legacy, malformed and unknown versions all retain the existing fallback.
  NatterAvatarSelection? decodeSelection(Object? value) {
    if (value is! Map || value.length != 5 || value['version'] != 1 ||
        value['character'] is! String || value['colourway'] is! String) {
      return null;
    }
    for (final expression in NatterAvatarExpression.values) {
      if (expression.name != value['expression']) continue;
      for (final accessory in NatterAvatarAccessory.values) {
        if (accessory.name != value['accessory']) continue;
        final selection = NatterAvatarSelection(
          character: value['character'] as String,
          colourway: value['colourway'] as String,
          expression: expression,
          accessory: accessory,
        );
        return assetFor(selection) == null ? null : selection;
      }
    }
    return null;
  }

  static Map<String, dynamic> _object(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Expected an avatar manifest object');
    }
    return value;
  }

  static double _number(Object? value, double min, double max) {
    if (value is! num || !value.isFinite || value < min || value > max) {
      throw const FormatException('Invalid avatar portrait crop');
    }
    return value.toDouble();
  }
}
