import 'package:flutter/material.dart';

import 'avatar_catalogue.dart';

/// One renderer for the same complete artwork at hero and chat-icon sizes.
/// No Firestore lookups, accessory overlays or behaviour-driven appearance.
class NatterAvatarArt extends StatelessWidget {
  const NatterAvatarArt({
    super.key,
    required this.catalogue,
    required this.selection,
    this.compact = false,
    this.size,
  });

  final NatterAvatarCatalogue catalogue;
  final NatterAvatarSelection selection;
  final bool compact;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final dimension = size ?? (compact ? 48.0 : 220.0);
    final character = catalogue.characterFor(selection);
    final path = catalogue.assetFor(selection);
    Widget fallback() => Center(
      child: Icon(Icons.person_outline_rounded,
        size: dimension * .45, color: const Color(0xFFB6C5DD)),
    );

    Widget artwork() => path == null ? fallback() : Image.asset(
      path,
      key: ValueKey(selection.character),
      fit: BoxFit.contain,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => fallback(),
    );

    final crop = character?.crop;
    return Semantics(
      image: true,
      label: character?.name ?? 'Avatar unavailable',
      child: SizedBox.square(
        dimension: dimension,
        child: compact
            ? DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF101E34),
                  border: Border.all(color: const Color(0x5939A7EF)),
                ),
                child: ClipOval(
                  child: path == null || crop == null
                      ? fallback()
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            Positioned(
                              left: dimension * crop.left,
                              top: dimension * crop.top,
                              width: dimension * crop.scale,
                              height: dimension * crop.scale,
                              child: artwork(),
                            ),
                          ],
                        ),
                ),
              )
            : artwork(),
      ),
    );
  }
}
