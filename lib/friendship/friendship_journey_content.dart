import 'package:flutter/material.dart';

import 'friendship_stage_icon.dart';
import 'friendship_moment_art.dart';

/// Read-only presentation: current relationship and historic moments are
/// independent. No score, unlocked state, or milestone writes.
enum FriendshipJourneyHistoryStatus { loading, ready, unavailable }

class FriendshipJourneyMoment {
  const FriendshipJourneyMoment({
    required this.type,
    required this.title,
    required this.description,
    this.date,
  });

  final String type;
  final String title;
  final String description;
  final DateTime? date;

  String get dateLabel {
    final value = date;
    if (value == null) return '';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${value.day} ${months[value.month - 1]} ${value.year}';
  }
}

// Event-specific fallback symbols and existing marker accent mapping.
IconData friendshipJourneyMomentIcon(String type) {
  switch (type) {
    case 'friendship_started':
    case 'friendship_begun':
      return Icons.waving_hand_rounded;
    case 'friendship_growing':
      return Icons.eco_rounded;
    case 'first_repair_moment':
    case 'recovering_friendship':
      return Icons.healing_rounded;
    case 'reconnected_friendship':
      return Icons.link_rounded;
    case 'one_month_together':
      return Icons.calendar_today_rounded;
    case 'consistent_kindness':
    case 'there_when_it_mattered':
      return Icons.favorite_rounded;
    case 'growing_trust':
    case 'trusted_friendship':
      return Icons.shield_rounded;
    case 'friendship_flourishing':
      return Icons.local_florist_rounded;
    default:
      return Icons.auto_awesome_rounded;
  }
}

String friendshipJourneyStageDescription(String stage) {
  switch (stage) {
    case 'growing':
      return 'Kind moments are helping your friendship take root.';
    case 'strong':
      return 'You are building understanding through the moments you share.';
    case 'trusted':
      return 'Care and respect are helping trust grow between you.';
    case 'flourishing':
      return 'Your friendship has a rich story of care and connection.';
    default:
      return 'Every friendship begins somewhere. Take your time getting to know each other.';
  }
}

class FriendshipJourneyContent extends StatelessWidget {
  const FriendshipJourneyContent({
    super.key,
    required this.friendName,
    required this.currentStage,
    required this.portrait,
    required this.historyStatus,
    required this.moments,
  });

  final String friendName;
  final String currentStage;
  final Widget portrait;
  final FriendshipJourneyHistoryStatus historyStatus;
  final List<FriendshipJourneyMoment> moments;

  static const _green = Color(0xFFA4D35A);
  static const _muted = Color(0xFFB7C5D9);
  static const _pink = Color(0xFFFF8EBB);
  static const _blue = Color(0xFF72C4FF);

  static BoxDecoration _glass({bool hero = false}) => BoxDecoration(
    color: Colors.white.withValues(alpha: hero ? 0.065 : 0.038),
    borderRadius: BorderRadius.circular(24),
    border: Border.all(
      color: hero
          ? _green.withValues(alpha: 0.18)
          : Colors.white.withValues(alpha: 0.09),
    ),
  );

  Widget _identity() => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _blue.withValues(alpha: 0.08),
          border: Border.all(color: _blue.withValues(alpha: 0.28)),
        ),
        child: ClipOval(child: portrait),
      ),
      const SizedBox(width: 14),
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('YOUR FRIENDSHIP', style: TextStyle(
            color: _muted, fontSize: 10, fontWeight: FontWeight.w800,
            letterSpacing: 1.6,
          )),
          const SizedBox(height: 4),
          Text('You & $friendName', style: const TextStyle(
            color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900,
            height: 1.12,
          )),
          const SizedBox(height: 5),
          const Text('A story you are growing together.', style: TextStyle(
            color: _muted, fontSize: 13, height: 1.35,
          )),
        ],
      )),
    ],
  );

  Widget _growth() {
    final stage = NatterFriendshipStageIcon.normalise(currentStage);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: _glass(hero: true),
      child: Column(
        children: [
          const Text('Your friendship today', style: TextStyle(
            color: _muted, fontSize: 13, fontWeight: FontWeight.w800,
          )),
          const SizedBox(height: 6),
          SizedBox(
            height: 142,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 160, height: 142,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(colors: [
                      _green.withValues(alpha: 0.14),
                      _green.withValues(alpha: 0),
                    ]),
                  ),
                ),
                NatterFriendshipStageIcon(
                  stage: stage, size: 136, compact: false,
                  excludeFromSemantics: true,
                ),
              ],
            ),
          ),
          Text(
            NatterFriendshipStageIcon.labelFor(stage),
            key: const ValueKey('journey-current-stage'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(friendshipJourneyStageDescription(stage),
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, fontSize: 14, height: 1.45),
          ),
          const SizedBox(height: 18),
          const Divider(color: Color(0x19FFFFFF), height: 1),
          const SizedBox(height: 12),
          const Text('Friendships grow in their own time', textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          // Every stage is visible; no locked/unlocked progress track.
          Row(children: [
            for (final key in NatterFriendshipStageIcon.stages)
              Expanded(child: Semantics(
                label: NatterFriendshipStageIcon.labelFor(key),
                selected: key == stage,
                child: Column(children: [
                  Container(
                    width: 42, height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: key == stage
                          ? _green.withValues(alpha: 0.11)
                          : Colors.transparent,
                      border: Border.all(color: key == stage
                          ? _green.withValues(alpha: 0.65)
                          : Colors.transparent),
                    ),
                    alignment: Alignment.center,
                    child: NatterFriendshipStageIcon(
                      stage: key, size: 32, compact: false,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    width: 4, height: 4,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: key == stage ? _green : Colors.transparent,
                    ),
                  ),
                ]),
              )),
          ]),
        ],
      ),
    );
  }

  Widget _moment(
    FriendshipJourneyMoment moment, {
    required bool first,
    required bool last,
  }) {
    final icon = friendshipJourneyMomentIcon(moment.type);
    final accent = icon == Icons.favorite_rounded || icon == Icons.healing_rounded
        ? _pink
        : icon == Icons.link_rounded || icon == Icons.shield_rounded ||
              icon == Icons.calendar_today_rounded ? _blue : _green;
    Widget connector(bool visible) => Center(
      child: Container(
        width: 1,
        color: visible
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.transparent,
      ),
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: 38, child: Column(children: [
            Expanded(child: connector(!first)),
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.09),
                border: Border.all(color: accent.withValues(alpha: 0.22)),
              ),
              alignment: Alignment.center,
              child: NatterFriendshipMomentArt(
                type: moment.type,
                fallbackIcon: icon,
                fallbackColor: accent,
              ),
            ),
            Expanded(child: connector(!last)),
            if (!last) SizedBox(height: 12, child: connector(true)),
          ])),
          const SizedBox(width: 10),
          Expanded(child: Padding(
            padding: EdgeInsets.only(bottom: last ? 0 : 12),
            child: Container(
              key: const ValueKey('journey-moment-card'),
              padding: const EdgeInsets.all(16),
              decoration: _glass(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (moment.dateLabel.isNotEmpty) ...[
                    Text(moment.dateLabel, style: const TextStyle(
                      color: _muted, fontSize: 11, fontWeight: FontWeight.w700,
                    )),
                    const SizedBox(height: 5),
                  ],
                  Text(moment.title, style: const TextStyle(
                    color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900,
                    height: 1.2,
                  )),
                  if (moment.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(moment.description, style: const TextStyle(
                      color: _muted, fontSize: 13, height: 1.45,
                    )),
                  ],
                ],
              ),
            ),
          )),
        ],
      ),
    );
  }

  Widget _historyMessage(String message) => Container(
    padding: const EdgeInsets.all(18),
    decoration: _glass(),
    child: Text(message, style: const TextStyle(
      color: _muted, fontSize: 14, height: 1.4,
    )),
  );

  @override
  Widget build(BuildContext context) {
    final hasMoments = historyStatus == FriendshipJourneyHistoryStatus.ready &&
        moments.isNotEmpty;
    return ListView.builder(
      key: const PageStorageKey('child-friendship-journey'),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      itemCount: 3 + (hasMoments ? moments.length : 1),
      itemBuilder: (context, index) {
        if (index == 0) return Padding(
          padding: const EdgeInsets.only(bottom: 20), child: _identity(),
        );
        if (index == 1) return Padding(
          padding: const EdgeInsets.only(bottom: 26), child: _growth(),
        );
        if (index == 2) return const Padding(
          padding: EdgeInsets.only(bottom: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Your story together', style: TextStyle(
              color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900,
            )),
            SizedBox(height: 5),
            Text('Little moments that have mattered.', style: TextStyle(
              color: _muted, fontSize: 13,
            )),
          ]),
        );
        if (hasMoments) {
          final i = index - 3;
          return _moment(
            moments[i],
            first: i == 0,
            last: i == moments.length - 1,
          );
        }
        switch (historyStatus) {
          case FriendshipJourneyHistoryStatus.loading:
            return _historyMessage('Getting your friendship moments ready…');
          case FriendshipJourneyHistoryStatus.unavailable:
            return _historyMessage('Your moments are unavailable right now. Try again when you are connected.');
          case FriendshipJourneyHistoryStatus.ready:
            return _historyMessage('No friendship moments to look back on yet. Your story is yours to grow.');
        }
      },
    );
  }
}
