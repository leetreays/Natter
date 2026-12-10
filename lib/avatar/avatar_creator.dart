import 'package:flutter/material.dart';

import '../main.dart'
    show
        NatterBrand,
        NatterChildBackground,
        NatterChildPrimaryButton,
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
  'Choose a character to represent you on Natter.',
  'Which colour feels right for you?',
  'Choose an expression you like.',
  'A little extra, if you want one.',
  'This is your character. You can change your look whenever you like.',
];

class _CreatorPage extends StatefulWidget {
  const _CreatorPage({
    super.key,
    required this.catalogue, required this.draft, required this.step,
    this.onAdvance, this.onBack, this.busy = false,
  });
  final NatterAvatarCatalogue catalogue;
  final ValueNotifier<NatterAvatarSelection?> draft;
  final int step;
  final VoidCallback? onAdvance;
  final VoidCallback? onBack;
  final bool busy;

  @override
  State<_CreatorPage> createState() => _CreatorPageState();
}

class _CreatorPageState extends State<_CreatorPage> {
  bool _moving = false;

  Future<void> _next() async {
    if (_moving || widget.busy || widget.draft.value == null) return;
    if (widget.onAdvance != null) {
      widget.onAdvance!();
      return;
    }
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
                    padding: const EdgeInsets.fromLTRB(12, 4, 20, 6),
                    child: Row(children: [
                      IconButton(
                        tooltip: widget.step == 0 ? 'Close creator' : 'Back',
                        onPressed: widget.busy ? null : (widget.onBack ?? () => Navigator.of(context).pop()),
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
                  Expanded(child: widget.step == 0
                    ? _characterPage(selection)
                    : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    children: [
                      Text(_titles[widget.step],
                        style: NatterChildTheme.screenTitle),
                      const SizedBox(height: 8),
                      Text(_subtitles[widget.step],
                        style: NatterChildTheme.screenSubtitle),
                      const SizedBox(height: 20),
                      if (selection != null) ...[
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
                      label: widget.busy ? 'Saving…' : widget.step == 4 ? 'That’s me!' : 'Continue',
                      icon: widget.step == 4
                          ? Icons.check_rounded : Icons.arrow_forward_rounded,
                      enabled: selection != null && !_moving && !widget.busy,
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

  /// Fit all six characters between the heading and fixed Continue button.
  /// On very short viewports or with large accessibility text, scrolling
  /// remains available rather than clipping content or shrinking text.
  Widget _characterPage(NatterAvatarSelection? selection) =>
      LayoutBuilder(builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final heading = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_titles[0], style: NatterChildTheme.screenTitle),
            const SizedBox(height: 4),
            Text(_subtitles[0], style: NatterChildTheme.screenSubtitle),
            const SizedBox(height: 12),
          ],
        );
        if (constraints.maxHeight < 280 || scale > 1.35) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            children: [
              heading,
              SizedBox(
                height: 3 * (115 * scale) + 16,
                child: _characterChoices(selection, forceTwoColumns: true),
              ),
            ],
          );
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading,
              Expanded(child: _characterChoices(selection)),
            ],
          ),
        );
      });

  Widget _characterChoices(
    NatterAvatarSelection? selection, {
    bool forceTwoColumns = false,
  }) {
    final items = widget.catalogue.characters.values.toList();
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 8.0;
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final columns = !forceTwoColumns &&
              (constraints.maxWidth >= 480 ||
                  (constraints.maxHeight < 320 && constraints.maxWidth >= 300))
          ? 3 : 2;
      final rows = (items.length / columns).ceil();
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      final availableHeight =
          (constraints.maxHeight - gap * (rows - 1)) / rows;
      final minHeight = 86.0 * scale.clamp(1.0, 3.0);
      final height = availableHeight.clamp(minHeight, 176.0 * scale.clamp(1.0, 3.0)).toDouble();
      final labelRoom = (scale > 1.35 ? 40 : 20) * scale;
      final imageSize = (height - 27 - labelRoom)
          .clamp(20.0, 152.0).toDouble()
          .clamp(20.0, (width - 20).clamp(20.0, 152.0).toDouble()).toDouble();
      return GridView.builder(
        padding: EdgeInsets.zero,
        physics: availableHeight >= minHeight
            ? const NeverScrollableScrollPhysics()
            : const ClampingScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: gap,
          mainAxisSpacing: gap,
          mainAxisExtent: height,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final character = items[index];
          return _ChoiceTile(
            key: ValueKey('character-${character.id}'),
            label: character.name,
            selected: selection?.character == character.id,
            centered: true,
            onTap: () {
              if (widget.draft.value?.character != character.id) {
                widget.draft.value = character.defaultSelection;
              }
            },
            child: NatterAvatarArt(
              catalogue: widget.catalogue,
              selection: selection?.character == character.id
                  ? selection! : character.defaultSelection,
              size: imageSize,
            ),
          );
        },
      );
    });
  }

  Widget _hero(NatterAvatarSelection selection) => _CreatorGlass(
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
      _CreatorGlass(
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
    this.centered = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final bool centered;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    onTap: onTap,
    excludeSemantics: true,
    child: Material(
      color: selected
          ? NatterChildTheme.connect.withValues(alpha: 0.10)
          : NatterChildTheme.surface.withValues(alpha: 0.14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NatterChildTheme.radiusMedium),
        side: BorderSide(
          color: selected
              ? NatterChildTheme.connect.withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.09),
          width: selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisSize: centered ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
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

/// Quiet translucent surfaces follow the live Chats glass treatment rather
/// than the heavier solid prototype panels. No expensive per-tile blur.
class _CreatorGlass extends StatelessWidget {
  const _CreatorGlass({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: NatterChildTheme.surface.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(NatterChildTheme.radiusLarge),
      border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
    ),
    child: child,
  );
}

/// Account integration hosts the five steps inside one app history route.
  /// Draft state belongs to this mount, not to a remembered browser page.
  /// A failed save leaves the final choice intact and allows a retry.
class NatterAvatarAccountFlow extends StatefulWidget {
  const NatterAvatarAccountFlow({
    super.key,
    required this.catalogue,
    required this.initialSelection,
    required this.onSave,
  });

  final NatterAvatarCatalogue catalogue;
  final NatterAvatarSelection? initialSelection;
  final Future<void> Function(NatterAvatarSelection selection) onSave;

  @override
  State<NatterAvatarAccountFlow> createState() => _NatterAvatarAccountFlowState();
}

class _NatterAvatarAccountFlowState extends State<NatterAvatarAccountFlow> {
  late final ValueNotifier<NatterAvatarSelection?> _draft =
      ValueNotifier(widget.initialSelection);
  int _step = 0;
  bool _saving = false;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _back() {
    if (_saving) return;
    if (_step == 0) {
      Navigator.of(context).pop();
    } else {
      setState(() => _step--);
    }
  }

  Future<void> _advance() async {
    if (_saving || _draft.value == null) return;
    if (_step < 4) {
      setState(() => _step++);
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave(_draft.value!);
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Your character could not be saved. Please try again when connected.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving && _step == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !_saving && _step > 0) {
        setState(() => _step--);
      }
    },
    child: _CreatorPage(
      key: ValueKey(_step),
      catalogue: widget.catalogue,
      draft: _draft,
      step: _step,
      onBack: _back,
      onAdvance: _advance,
      busy: _saving,
    ),
  );
}
