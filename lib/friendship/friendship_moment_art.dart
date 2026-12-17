import 'package:flutter/material.dart';

/// Decorative artwork for historical events, not relationship stages.
/// The accompanying card supplies the accessible event title.
class NatterFriendshipMomentArt extends StatelessWidget {
  const NatterFriendshipMomentArt({
    super.key,
    required this.type,
    required this.fallbackIcon,
    required this.fallbackColor,
  });

  final String type;
  final IconData fallbackIcon;
  final Color fallbackColor;
  static const double size = 28;

  static const _art = <String, String>{
    'friendship_started': 'beginning',
    'friendship_begun': 'beginning',
    'friendship_growing': 'growth',
    'first_repair_moment': 'repair',
    'recovering_friendship': 'repair',
    'reconnected_friendship': 'reconnect',
    'one_month_together': 'time',
    'consistent_kindness': 'kindness',
    'there_when_it_mattered': 'kindness',
    'growing_trust': 'trust',
    'trusted_friendship': 'trust',
    'friendship_flourishing': 'flourish',
  };

  static String? assetPath(String type) {
    final name = _art[type];
    return name == null ? null : 'assets/friendship_moments/$name.png';
  }

  @override
  Widget build(BuildContext context) {
    final path = assetPath(type);
    final fallback = Icon(fallbackIcon, size: 18, color: fallbackColor);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: path == null
            ? Center(child: fallback)
            : Image.asset(
                path,
                width: size,
                height: size,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
                excludeFromSemantics: true,
                errorBuilder: (_, __, ___) => Center(child: fallback),
              ),
      ),
    );
  }
}
