import 'package:flutter/material.dart';

import '../main.dart'
    show
        NatterBrand,
        NatterChildBackground,
        NatterChildPrimaryButton,
        NatterChildSurface,
        NatterChildSurfaceStyle,
        NatterChildTheme;
import 'avatar_art.dart';
import 'avatar_catalogue.dart';

/// A local draft. The caller owns saving and permission checks; this flow
/// deliberately performs no account writes. Back preserves the draft and
/// cancelling returns null. A completed selection is returned to the caller.
Future<NatterAvatarSelection?> openNatterAvatarCreator(
  BuildContext context, {
  required NatterAvatarCatalogue catalogue,
  NatterAvatarSelection? initialSelection,
}) async {
  final initial = initialSelection != null &&
          catalogue.assetFor(initialSelection) != null
      ? initialSelection
      : null;
  final draft = ValueNotifier<NatterAvatarSelection?>(initial);
  try {
    return await Navigator.of(context).push<NatterAvatarSelection>(
      MaterialPageRoute(
        builder: (_) => _CreatorPage(
          catalogue: catalogue, draft: draft, step: 0,
        ),
      ),
    );
  } finally {
    draft.dispose();
  }
}

const _titles = [
  'Choose your character',
  'Make it yours',
  'Give it some character',
  'Add a finishing touch',
  'This is me',
];
const _subtitles = [
  'Pick a friend to represent you on Natter.',
  'Which colour feels right for you?',
  'Choose an expression you like.',
  'A little extra, if you want one.',
  'This is your character. You can change your look whenever you like.',
];

class _CreatorPage extends StatefulWidget {
  const _CreatorPage({
    required this.catalogue, required this.draft, required this.step,
  });
  final NatterAvatarCatalogue catalogue;
  final ValueNotifier<NatterAvatarSelection?> draft;
  final int step;

  @override
  State<_CreatorPage> createState() => _CreatorPageState();
}

class _CreatorPageState extends State<_CreatorPage> {
  bool _moving = false;

  Future<void> _next() async {
    if (_moving || widget.draft.value == null) return;
    if (widget.step == 4) {
      setState(() => _moving = true);
      Navigator.of(context).pop(widget.draft.value);
      return;
    }
    setState(() => _moving = true);
    final result = await Navigator.of(context).push<NatterAvatarSelection>(
      MaterialPageRoute(builder: (_) => _CreatorPage(
        catalogue: widget.catalogue, draft: widget.draft, step: widget.step + 1,
      )),
    );
    if (!mounted) return;
    if (result != null) {
      Navigator.of(context).pop(result);
    } else {
      setState(() => _moving = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<NatterAvatarSelection?>(
    valueListenable: widget.draft,
    builder: (context, selection, _) {
      return Scaffold(
        backgroundColor: NatterChildTheme.background,
        body: Stack(children: [
          const Positioned.fill(child: NatterChildBackground()),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Column(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 20, 8),
                    child: Row(children: [
                      IconButton(
                        tooltip: widget.step == 0 ? 'Close creator' : 'Back',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(widget.step == 0
                            ? Icons.close_rounded : Icons.arrow_back_rounded),
                        color: NatterChildTheme.textPrimary,
                      ),
                      Image.asset(NatterBrand.logoPath, height: 32),
                      const Spacer(),
                      Text('${widget.step + 1} of 5',
                        style: NatterChildTheme.caption),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Semantics(
                      label: 'Step ${widget.step + 1} of 5',
                      child: Row(
                        children: List.generate(5, (index) => Expanded(
                          child: Container(
                            height: 4,
                            margin: EdgeInsets.only(right: index == 4 ? 0 : 5),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: index <= widget.step
                                  ? NatterChildTheme.connect
                                  : NatterChildTheme.borderStrong,
                            ),
                          ),
                        )),
                      ),
                    ),
                  ),
                  Expanded(child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    children: [
                      Text(_titles[widget.step],
                        style: NatterChildTheme.screenTitle),
                      const SizedBox(height: 8),
                      Text(_subtitles[widget.step],
                        style: NatterChildTheme.screenSubtitle),
                      const SizedBox(height: 20),
                      if (widget.step == 0)
                        _characterChoices(selection)
                      else if (selection != null) ...[
                        _hero(selection),
                        const SizedBox(height: 16),
                        if (widget.step == 4)
                          _identityPreview(selection)
                        else
                          _detailChoices(selection),
                      ],
                    ],
                  )),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                    child: NatterChildPrimaryButton(
                      label: widget.step == 4 ? 'That’s me!' : 'Continue',
                      icon: widget.step == 4
                          ? Icons.check_rounded : Icons.arrow_forward_rounded,
                      enabled: selection != null && !_moving,
                      onPressed: _next,
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      );
    },
  );

  Widget _characterChoices(NatterAvatarSelection? selection) {
    final items = widget.catalogue.characters.values.toList();
    return LayoutBuilder(builder: (context, constraints) {
      final width = (constraints.maxWidth - 12) / 2;
      return Wrap(spacing: 12, runSpacing: 12, children: [
        for (final character in items)
          SizedBox(
            width: width,
            child: _ChoiceTile(
              key: ValueKey('character-${character.id}'),
              label: character.name,
              selected: selection?.character == character.id,
              onTap: () {
                if (widget.draft.value?.character != character.id) {
                  widget.draft.value = character.defaultSelection;
                }
              },
              child: NatterAvatarArt(
                catalogue: widget.catalogue,
                selection: selection?.character == character.id
                    ? selection! : character.defaultSelection,
                size: (width - 20).clamp(32.0, 152.0).toDouble(),
              ),
            ),
          ),
      ]);
    });
  }

  Widget _hero(NatterAvatarSelection selection) => NatterChildSurface(
    style: NatterChildSurfaceStyle.hero,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    child: Column(children: [
      LayoutBuilder(builder: (context, constraints) => Center(
        child: NatterAvatarArt(
          catalogue: widget.catalogue, selection: selection,
          size: constraints.maxWidth.clamp(40.0, 220.0).toDouble(),
        ),
      )),
      Text(widget.catalogue.characterFor(selection)!.name,
        style: NatterChildTheme.heroTitle),
    ]),
  );

  Widget _detailChoices(NatterAvatarSelection selection) {
    final character = widget.catalogue.characterFor(selection)!;
    final options = <(String, String, NatterAvatarSelection)>[];
    switch (widget.step) {
      case 1:
        for (final colour in character.colours) {
          options.add((colour.id, colour.label,
            selection.copyWith(colourway: colour.id)));
        }
        break;
      case 2:
        for (final expression in NatterAvatarExpression.values) {
          options.add((expression.name, _label(expression.name),
            selection.copyWith(expression: expression)));
        }
        break;
      case 3:
        for (final accessory in NatterAvatarAccessory.values) {
          options.add((accessory.name,
            accessory == NatterAvatarAccessory.none
                ? 'No accessory' : _label(accessory.name),
            selection.copyWith(accessory: accessory)));
        }
        break;
    }
    return LayoutBuilder(builder: (context, constraints) {
      final width = (constraints.maxWidth - 16) / 3;
      return Wrap(spacing: 8, runSpacing: 8, children: [
        for (final option in options)
          SizedBox(
            width: width,
            child: _ChoiceTile(
              key: ValueKey('option-${option.$1}'),
              label: option.$2,
              selected: selection == option.$3,
              onTap: () => widget.draft.value = option.$3,
              child: NatterAvatarArt(
                catalogue: widget.catalogue, selection: option.$3,
                compact: widget.step == 2,
                size: (width - 16).clamp(32.0, 108.0).toDouble(),
              ),
            ),
          ),
      ]);
    });
  }

  Widget _identityPreview(NatterAvatarSelection selection) =>
      NatterChildSurface(
        style: NatterChildSurfaceStyle.quiet,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            NatterAvatarArt(catalogue: widget.catalogue,
              selection: selection, compact: true),
            const SizedBox(width: 12),
            const Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your chat portrait', style: NatterChildTheme.cardTitle),
                Text('A little picture that represents you.',
                  style: NatterChildTheme.body),
              ],
            )),
          ]),
          const SizedBox(height: 18),
          const Text('Behind every character is a real person.',
            style: NatterChildTheme.sectionTitle),
          const SizedBox(height: 8),
          const Text('Your words matter more than how your character looks.',
            style: NatterChildTheme.body),
        ]),
      );

  static String _label(String value) =>
      value[0].toUpperCase() + value.substring(1);
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    super.key, required this.label, required this.selected,
    required this.onTap, required this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    onTap: onTap,
    excludeSemantics: true,
    child: Material(
      color: selected ? NatterChildTheme.surfaceRaised : NatterChildTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NatterChildTheme.radiusMedium),
        side: BorderSide(
          color: selected ? NatterChildTheme.connect : NatterChildTheme.borderStrong,
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Stack(alignment: Alignment.topRight, children: [
              Center(child: child),
              if (selected)
                const Icon(Icons.check_circle_rounded,
                  size: 20, color: NatterChildTheme.connect),
            ]),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center,
              style: NatterChildTheme.bodyStrong),
          ]),
        ),
      ),
    ),
  );
}
