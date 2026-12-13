import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'avatar_art.dart';
import 'avatar_catalogue.dart';
import 'avatar_creator.dart';
import 'quiet_freeze_trace.dart';

/// Only the linked child's existing private profile is used. No friend
/// projection, global profile lookup or changes to the legacy avatar field.
class NatterOwnAvatarSource {
  const NatterOwnAvatarSource({
    required this.document,
    required this.authUid,
    required this.isCurrentSession,
  });

  final DocumentReference<Map<String, dynamic>> document;
  final String authUid;
  final bool Function() isCurrentSession;

  bool get isCurrent =>
      isCurrentSession() && FirebaseAuth.instance.currentUser?.uid == authUid;

  bool owns(Map<String, dynamic>? data) =>
      isCurrent && data != null && data['linkedAuthUid'] == authUid;

  Future<NatterAvatarSelection?> load(NatterAvatarCatalogue catalogue) async {
    if (!isCurrent) throw StateError('Child session changed');
    final snapshot = await document.get(const GetOptions(source: Source.server));
    if (!owns(snapshot.data())) throw StateError('Child session not linked');
    return catalogue.decodeSelection(snapshot.data()?['avatarSelection']);
  }

  Future<void> save(
    NatterAvatarCatalogue catalogue,
    NatterAvatarSelection selection,
  ) async {
    final payload = catalogue.encodeSelection(selection);
    if (!isCurrent) throw StateError('Child session changed');
    // A transaction requires a server connection. Do not claim success for
    // an offline queued write or update a child whose linkage has changed.
    QuietFreezeTrace.add('own avatar save requested');
    await document.firestore.runTransaction<void>((transaction) async {
      if (!isCurrent) throw StateError('Child session changed');
      final snapshot = await transaction.get(document);
      if (!owns(snapshot.data())) throw StateError('Child session not linked');
      transaction.update(document, {'avatarSelection': payload});
    });
    QuietFreezeTrace.add('own avatar save committed');
  }
}

Future<NatterAvatarCatalogue>? _catalogueFuture;
Future<NatterAvatarCatalogue> _loadCatalogue() =>
    _catalogueFuture ??= NatterAvatarCatalogue.load().catchError((Object error) {
      _catalogueFuture = null;
      throw error;
    });

/// Render a selection already received through an authorised data source.
  /// No database requests, account writes or user-controlled image URLs.
class NatterSavedAvatarPortrait extends StatelessWidget {
  const NatterSavedAvatarPortrait({
    super.key,
    required this.selectionData,
    required this.fallback,
    this.size = 48,
    this.catalogueFuture,
  });

  final Object? selectionData;
  final Widget fallback;
  final double size;

  // Tests can provide the catalogue explicitly. Production uses the shared
  // bundled catalogue cache, not a separate asset load per family member.
  final Future<NatterAvatarCatalogue>? catalogueFuture;

  @override
  Widget build(BuildContext context) {
    if (selectionData == null) return fallback;
    return FutureBuilder<NatterAvatarCatalogue>(
      future: catalogueFuture ?? _loadCatalogue(),
      builder: (context, snapshot) {
        if (snapshot.hasError || !snapshot.hasData) return fallback;
        final catalogue = snapshot.data!;
        final choice = catalogue.decodeSelection(selectionData);
        if (choice == null) return fallback;
        // Use the entire identity as a key so a previous image cannot remain
        // visible while artwork for a different selection is decoding.
        return NatterAvatarArt(
          key: ValueKey(choice),
          catalogue: catalogue,
          selection: choice,
          compact: true,
          size: size,
        );
      },
    );
  }
}

/// A private, child-specific stream. Never show a selection on a permission error.
class NatterOwnAvatarPortrait extends StatefulWidget {
  const NatterOwnAvatarPortrait({
    super.key,
    required this.source,
    required this.fallback,
    this.size = 48,
  });
  final NatterOwnAvatarSource source;
  final Widget fallback;
  final double size;

  @override
  State<NatterOwnAvatarPortrait> createState() => _NatterOwnAvatarPortraitState();
}

class _NatterOwnAvatarPortraitState extends State<NatterOwnAvatarPortrait> {
  late Future<NatterAvatarCatalogue> _catalogue;
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _stream;

  @override
  void initState() {
    super.initState();
    _bind();
  }

  void _bind() {
    _catalogue = _loadCatalogue();
    _stream = widget.source.document.snapshots(includeMetadataChanges: true);
  }

  @override
  void didUpdateWidget(covariant NatterOwnAvatarPortrait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source.document.path != widget.source.document.path ||
        oldWidget.source.authUid != widget.source.authUid) {
      _bind();
    }
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<NatterAvatarCatalogue>(
        future: _catalogue,
        builder: (context, catalogue) {
          if (!catalogue.hasData || catalogue.hasError ||
              !widget.source.isCurrent) return widget.fallback;
          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _stream,
            builder: (context, snapshot) {
              final data = snapshot.data?.data();
              if (snapshot.hasError || snapshot.data?.metadata.hasPendingWrites == true ||
                  !widget.source.owns(data)) {
                return widget.fallback;
              }
              final selection = catalogue.data!.decodeSelection(data?['avatarSelection']);
              if (selection == null) return widget.fallback;
              return NatterAvatarArt(
                catalogue: catalogue.data!, selection: selection,
                compact: true, size: widget.size,
              );
            },
          );
        },
      );
}

/// Fresh server read whenever the account editor route is mounted, including
/// a browser history restoration. A stale session cannot save.
class NatterOwnAvatarEditor extends StatefulWidget {
  const NatterOwnAvatarEditor({super.key, required this.source});
  final NatterOwnAvatarSource source;

  @override
  State<NatterOwnAvatarEditor> createState() => _NatterOwnAvatarEditorState();
}

class _NatterOwnAvatarEditorState extends State<NatterOwnAvatarEditor> {
  late Future<(NatterAvatarCatalogue, NatterAvatarSelection?)> _initial = _load();

  Future<(NatterAvatarCatalogue, NatterAvatarSelection?)> _load() async {
    final catalogue = await _loadCatalogue();
    return (catalogue, await widget.source.load(catalogue));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _initial,
    builder: (context, snapshot) {
      if (snapshot.hasError || !widget.source.isCurrent) {
        return Scaffold(
          backgroundColor: const Color(0xFF06112E),
          appBar: AppBar(title: const Text('Your character')),
          body: Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Your character is unavailable. Please check your connection.',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white)),
              TextButton(
                onPressed: () => setState(() => _initial = _load()),
                child: const Text('Try again'),
              ),
            ]),
          )),
        );
      }
      if (!snapshot.hasData) {
        return const Scaffold(
          backgroundColor: Color(0xFF06112E),
          body: Center(child: CircularProgressIndicator()),
        );
      }
      final (catalogue, selection) = snapshot.data!;
      return NatterAvatarAccountFlow(
        catalogue: catalogue,
        initialSelection: selection,
        onSave: (choice) => widget.source.save(catalogue, choice),
      );
    },
  );
}
