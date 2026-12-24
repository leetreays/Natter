import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../friendship_moment_notice.dart';

typedef ParentFriend = ({String id, String friendName, String stage});
typedef ParentFriendPage = ({List<ParentFriend> items, String? next});
typedef ParentMoment = ({String type, DateTime date});
typedef ParentJourney = ({
  String title,
  String stage,
  List<ParentMoment> moments,
});

/// Only the two content-free callable responses enter the parent UI.
class ParentFriendshipRepository {
  const ParentFriendshipRepository();

  static final approvals = ValueNotifier<int>(0);

  String? get parentId {
    final user = FirebaseAuth.instance.currentUser;
    return user == null || user.isAnonymous ? null : user.uid;
  }

  Stream<String?> get accounts => FirebaseAuth.instance.authStateChanges().map(
    (user) => user == null || user.isAnonymous ? null : user.uid,
  );

  Future<Map> request(String name, Map<String, String> args) async {
    final callable = FirebaseFunctions.instanceFor(
      region: 'europe-west2',
    ).httpsCallable(name);
    return (await callable.call<Map<String, dynamic>>(args)).data;
  }

  String _stage(Map row) {
    final stage = row['stage'] as String;
    if (!friendshipStageOrder.contains(stage)) throw const FormatException();
    return stage;
  }

  Future<ParentFriendPage> list(
    String childId,
    ParentFriendPage? previous,
  ) async {
    final after = previous?.next;
    final page = await request('getParentFriendships', {
      'childId': childId,
      'after': ?after,
    });
    final next = page['next'] as String?;
    final items = <ParentFriend>[...?previous?.items];
    for (final row in (page['items'] as List).cast<Map>()) {
      items.add((
        id: row['friendshipId'] as String,
        friendName: row['friendName'] as String,
        stage: _stage(row),
      ));
    }
    if (!page.containsKey('next') ||
        (next != null &&
            (items.isEmpty || next == after || next != items.last.id))) {
      throw const FormatException();
    }
    return (items: items, next: next);
  }

  Future<ParentJourney> journey(String childId, String id) async {
    final data = await request('getParentFriendshipJourney', {
      'childId': childId,
      'friendshipId': id,
    });
    final names = (data['names'] as List).cast<String>();
    if (names.length != 2) throw const FormatException();
    final moments = (data['moments'] as List)
        .cast<Map>()
        .map(
          (row) => (
            type: row['type'] as String,
            date: DateTime.fromMillisecondsSinceEpoch(row['dateMs'] as int),
          ),
        )
        .toList();
    return (title: names.join(' & '), stage: _stage(data), moments: moments);
  }
}

/// One visible route, account and child at a time. No persistent parent cache.
/// Returning from another route, retrying or resuming always starts at page one.
class ParentRelationshipLoader<T extends Object> extends StatefulWidget {
  const ParentRelationshipLoader({
    super.key,
    required this.childId,
    this.friendshipId,
    required this.load,
    required this.builder,
    this.hasMore,
    this.repository = const ParentFriendshipRepository(),
  });

  final String childId;
  final String? friendshipId;
  final Future<T> Function(T? previous) load;
  final Widget Function(BuildContext, T) builder;
  final bool Function(T)? hasMore;
  final ParentFriendshipRepository repository;

  @override
  State<ParentRelationshipLoader<T>> createState() =>
      _ParentRelationshipLoaderState<T>();
}

class _ParentRelationshipLoaderState<T extends Object>
    extends State<ParentRelationshipLoader<T>>
    with WidgetsBindingObserver {
  late final String? _owner;
  late final StreamSubscription<String?> _accounts;
  int _revision = 0;
  bool _visible = false;
  bool _foreground = true;
  bool _busy = false;
  bool _expired = false;
  T? _result;

  bool get _authorised =>
      !_expired && _owner != null && widget.repository.parentId == _owner;

  @override
  void initState() {
    super.initState();
    _owner = widget.repository.parentId;
    _accounts = widget.repository.accounts.listen((account) {
      if (mounted && account != _owner) {
        _expired = true;
        _refresh();
      }
    });
    WidgetsBinding.instance.addObserver(this);
    ParentFriendshipRepository.approvals.addListener(_refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = ModalRoute.isCurrentOf(context) ?? true;
    if (_visible != visible) {
      _visible = visible;
      _refresh();
    }
  }

  @override
  void didUpdateWidget(ParentRelationshipLoader<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId ||
        oldWidget.friendshipId != widget.friendshipId) {
      _refresh();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _refresh();
  }

  void _refresh() => _fetch(null);

  Future<void> _fetch(T? previous) async {
    final revision = ++_revision;
    setState(() {
      _result = previous;
      _busy = _authorised && _visible && _foreground;
    });
    if (!_busy) return;

    T? value;
    try {
      value = await widget.load(previous);
    } catch (_) {
      // Never show raw errors, a default stage or a false empty state.
    }
    if (!mounted || revision != _revision) return;
    setState(() {
      _busy = false;
      _result = _authorised ? value : null;
    });
  }

  @override
  void dispose() {
    ParentFriendshipRepository.approvals.removeListener(_refresh);
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_accounts.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = _result;
    if (!_visible || !_foreground) return const SizedBox.shrink();
    if (_authorised && data != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          widget.builder(context, data),
          if (widget.hasMore?.call(data) == true)
            TextButton(
              onPressed: _busy ? null : () => _fetch(data),
              child: Text(_busy ? 'Loading…' : 'Show more friendships'),
            ),
        ],
      );
    }
    if (_busy && _authorised) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      children: [
        const Text(
          'Friendship information is unavailable right now.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white),
        ),
        if (_authorised)
          TextButton(onPressed: _refresh, child: const Text('Try again')),
      ],
    );
  }
}
