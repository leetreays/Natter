import 'package:flutter/material.dart';

/// Shared presentation-only mapping. Existing friendship stage logic is unchanged.
class NatterFriendshipStageIcon extends StatelessWidget {
  const NatterFriendshipStageIcon({
    super.key,
    required this.stage,
    this.size = 24,
    this.compact = true,
    this.excludeFromSemantics = false,
  });

  final String stage;
  final double size;
  final bool compact;
  final bool excludeFromSemantics;

  static const stages = <String>[
    'seedling', 'growing', 'strong', 'trusted', 'flourishing',
  ];
  static const _emoji = <String, String>{
    'seedling': '🌰', 'growing': '🌱', 'strong': '🌿',
    'trusted': '🌳', 'flourishing': '✨',
  };

  static String normalise(String stage) =>
      stages.contains(stage) ? stage : 'seedling';

  static String assetPath(String stage, {bool compact = true}) =>
      'assets/friendship_stages/${normalise(stage)}${compact ? '_compact' : ''}.png';

  static String labelFor(String stage) {
    final key = normalise(stage);
    return '${key[0].toUpperCase()}${key.substring(1)} friendship';
  }

  @override
  Widget build(BuildContext context) {
    final key = normalise(stage);
    return SizedBox.square(
      dimension: size,
      child: Image.asset(
        assetPath(key, compact: compact),
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        semanticLabel: labelFor(key),
        excludeFromSemantics: excludeFromSemantics,
        errorBuilder: (_, __, ___) {
          final fallback = Center(
            child: Text(_emoji[key]!, style: TextStyle(fontSize: size * 0.68)),
          );
          return excludeFromSemantics
              ? ExcludeSemantics(child: fallback)
              : Semantics(label: labelFor(key), excludeSemantics: true, child: fallback);
        },
      ),
    );
  }
}
