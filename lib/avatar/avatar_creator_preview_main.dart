import 'package:flutter/material.dart';

import '../main.dart' show NatterBrand, NatterChildBackground,
    NatterChildPrimaryButton, NatterChildTheme;
import 'avatar_art.dart';
import 'avatar_catalogue.dart';
import 'avatar_creator.dart';

void main() => runApp(const NatterAvatarCreatorPreview());

/// Isolated local entry point: no Firebase initialisation or writes.
class NatterAvatarCreatorPreview extends StatelessWidget {
  const NatterAvatarCreatorPreview({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Natter • Avatar Creator',
    debugShowCheckedModeBanner: false,
    // Match the production NatterApp base theme, not the old artwork lab font.
    theme: ThemeData.light().copyWith(
      scaffoldBackgroundColor: NatterChildTheme.background,
      colorScheme: ThemeData.light().colorScheme.copyWith(
        primary: NatterBrand.blue,
        secondary: NatterBrand.green,
      ),
    ),
    home: const _PreviewHome(),
  );
}

class _PreviewHome extends StatefulWidget {
  const _PreviewHome();
  @override
  State<_PreviewHome> createState() => _PreviewHomeState();
}

class _PreviewHomeState extends State<_PreviewHome> {
  late final Future<NatterAvatarCatalogue> _catalogue =
      NatterAvatarCatalogue.load();
  NatterAvatarSelection? _confirmed;
  bool _opening = false;

  Future<void> _open(NatterAvatarCatalogue catalogue, {bool fresh = false}) async {
    if (_opening) return;
    setState(() => _opening = true);
    final result = await openNatterAvatarCreator(context,
      catalogue: catalogue, initialSelection: fresh ? null : _confirmed);
    if (!mounted) return;
    setState(() {
      _opening = false;
      if (result != null) _confirmed = result;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(children: [
      const Positioned.fill(child: NatterChildBackground()),
      SafeArea(child: FutureBuilder<NatterAvatarCatalogue>(
        future: _catalogue,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Catalogue unavailable: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final catalogue = snapshot.data!;
          return Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                Center(child: Image.asset(NatterBrand.logoPath, height: 48)),
                const SizedBox(height: 24),
                Text(_confirmed == null ? 'Your Natter character' : 'Your character is ready',
                  style: NatterChildTheme.screenTitle,
                  textAlign: TextAlign.center),
                const SizedBox(height: 12),
                if (_confirmed != null)
                  Center(child: NatterAvatarArt(
                    catalogue: catalogue, selection: _confirmed!)),
                if (_confirmed != null)
                  Center(child: NatterAvatarArt(
                    catalogue: catalogue, selection: _confirmed!, compact: true)),
                const SizedBox(height: 18),
                NatterChildPrimaryButton(
                  label: _confirmed == null ? 'Create your character' : 'Edit your character',
                  onPressed: () => _open(catalogue),
                  enabled: !_opening,
                ),
                if (_confirmed != null)
                  TextButton(onPressed: _opening ? null : () => _open(catalogue, fresh: true),
                    child: const Text('Try a new character')),
                const SizedBox(height: 16),
                const Text('Local design preview — nothing is saved to an account.',
                  textAlign: TextAlign.center, style: NatterChildTheme.caption),
              ],
            ),
          ));
        },
      )),
    ]),
  );
}
