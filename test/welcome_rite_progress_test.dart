import 'package:flutter_test/flutter_test.dart';
import '../lib/avatar/welcome_rite_progress.dart';

void main() {
  const promises = ['Be kind', 'Take breaks', 'Keep it text-only'];

  test('completed accounts never resume stale welcome stages', () {
    for (final stage in [null, 'promises', 'character', 'ceremony']) {
      final progress = WelcomeRiteProgress.fromProfile({
        'hasCompletedChildRite': true,
        'welcomeRiteStage': stage,
        'promises': promises,
      });
      expect(progress.stage, WelcomeRiteStage.complete);
      expect(progress.pending, isFalse);
    }
  });

  test('unmarked legacy profiles remain distinguishable from pending welcome', () {
    expect(WelcomeRiteProgress.fromProfile({}).stage, WelcomeRiteStage.legacy);
    expect(WelcomeRiteProgress.fromProfile({
      'hasCompletedChildRite': false,
      'promises': promises,
    }).pending, isFalse);
    final started = WelcomeRiteProgress.fromProfile({'welcomeRiteStage': 'promises'});
    expect(started.stage, WelcomeRiteStage.promises);
    expect(started.pending, isTrue);
  });

  test('sealed promises survive refresh at character and ceremony steps', () {
    for (final stage in [WelcomeRiteStage.character, WelcomeRiteStage.ceremony]) {
      final progress = WelcomeRiteProgress.fromProfile({
        'welcomeRiteStage': stage.name,
        'promises': promises,
      });
      expect(progress.stage, stage);
      expect(progress.promises, promises);
      expect(progress.pending, isTrue);
      expect(() => progress.promises.add('new'), throwsUnsupportedError);
    }
  });

  test('invalid or duplicate promises cannot advance the welcome', () {
    for (final invalid in [
      null, 'not a list', ['Be kind'], ['Be kind', 'Be kind', 'Take breaks'],
      ['Be kind', 'Take breaks', 'unknown'],
      ['Be kind', 'Take breaks', 'Keep it text-only', 1],
    ]) {
      expect(WelcomeRiteProgress.fromProfile({
        'welcomeRiteStage': 'ceremony',
        'promises': invalid,
      }).stage, WelcomeRiteStage.promises);
    }
    expect(validWelcomePromises(promises), isTrue);
  });

  test('saving or skipping a character is not itself Rite completion', () {
    final profile = <String, dynamic>{
      'welcomeRiteStage': 'ceremony',
      'promises': promises,
    };
    expect(WelcomeRiteProgress.fromProfile(profile).stage, WelcomeRiteStage.ceremony);
    profile['avatarSelection'] = {'character': 'brim'};
    expect(WelcomeRiteProgress.fromProfile(profile).pending, isTrue);
    profile['hasCompletedChildRite'] = true;
    expect(WelcomeRiteProgress.fromProfile(profile).stage, WelcomeRiteStage.complete);
  });
}
