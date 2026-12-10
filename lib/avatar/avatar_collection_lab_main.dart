import 'package:flutter/material.dart';

import '../main.dart' show NatterBrand, NatterChildBackground;
import 'avatar_art.dart';
import 'avatar_catalogue.dart';

void main() => runApp(const NatterCollectionLab());

/// Local-only technical verification, not the finished child-facing creator.
class NatterCollectionLab extends StatelessWidget {
  const NatterCollectionLab({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Natter • Collection Lab',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      fontFamily: 'NatterNunito',
      scaffoldBackgroundColor: const Color(0xFF081934),
    ),
    home: const _CollectionScreen(),
  );
}

class _CollectionScreen extends StatefulWidget {
  const _CollectionScreen();

  @override
  State<_CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<_CollectionScreen> {
  late final Future<NatterAvatarCatalogue> _catalogue =
      NatterAvatarCatalogue.load();
  NatterAvatarSelection? _selection;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        const Positioned.fill(child: NatterChildBackground()),
        SafeArea(
          child: FutureBuilder<NatterAvatarCatalogue>(
            future: _catalogue,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Catalogue unavailable: ${snapshot.error}'));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final catalogue = snapshot.data!;
              final selection = _selection ??
                  catalogue.characters['brim']!.defaultSelection;
              final character = catalogue.characterFor(selection)!;
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 36),
                children: [
                  Row(children: [
                    Image.asset(NatterBrand.logoPath, height: 34),
                    const Spacer(),
                    const Text('COLLECTION LAB', style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w800,
                      letterSpacing: 1.3,
                    )),
                  ]),
                  const SizedBox(height: 22),
                  const Text('The Natter collection', style: TextStyle(
                    fontSize: 28, fontWeight: FontWeight.w900,
                  )),
                  const Text('6 characters · 162 approved looks · local preview only'),
                  const SizedBox(height: 20),
                  _section('Character', [
                    for (final item in catalogue.characters.values)
                      ChoiceChip(
                        label: Text(item.name),
                        selected: item.id == selection.character,
                        onSelected: (_) => setState(() {
                          _selection = item.defaultSelection;
                        }),
                      ),
                  ]),
                  const SizedBox(height: 12),
                  Center(child: NatterAvatarArt(
                    catalogue: catalogue, selection: selection,
                  )),
                  Center(child: Text(character.name, style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800,
                  ))),
                  const SizedBox(height: 10),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    NatterAvatarArt(catalogue: catalogue, selection: selection,
                      compact: true),
                    const SizedBox(width: 12),
                    const Text('48px chat portrait'),
                  ]),
                  const SizedBox(height: 18),
                  _section('Colour', [
                    for (final colour in character.colours)
                      ChoiceChip(
                        avatar: CircleAvatar(backgroundColor: Color(colour.argb)),
                        label: Text(colour.label),
                        selected: colour.id == selection.colourway,
                        onSelected: (_) => setState(() {
                          _selection = selection.copyWith(colourway: colour.id);
                        }),
                      ),
                  ]),
                  _section('Expression', [
                    for (final expression in NatterAvatarExpression.values)
                      ChoiceChip(
                        label: Text(_label(expression.name)),
                        selected: expression == selection.expression,
                        onSelected: (_) => setState(() {
                          _selection = selection.copyWith(expression: expression);
                        }),
                      ),
                  ]),
                  _section('Accessory', [
                    for (final accessory in NatterAvatarAccessory.values)
                      ChoiceChip(
                        label: Text(_label(accessory.name)),
                        selected: accessory == selection.accessory,
                        onSelected: (_) => setState(() {
                          _selection = selection.copyWith(accessory: accessory);
                        }),
                      ),
                  ]),
                  const SizedBox(height: 18),
                  const Text('Behind every character is a real person.',
                    textAlign: TextAlign.center),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );

  static String _label(String value) =>
      value[0].toUpperCase() + value.substring(1);

  Widget _section(String title, List<Widget> choices) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 5, children: choices),
      ],
    ),
  );
}
