/// Private child welcome progress, separate from eventual graduation.
/// Existing completed profiles take precedence over any unfinished marker.
enum WelcomeRiteStage { legacy, promises, character, ceremony, complete }

const welcomePromiseOptions = [
  'Be kind',
  'No secrets from adults',
  'If it feels weird, stop',
  'Ask before adding friends',
  'Keep it text-only',
  'Take breaks',
];

bool validWelcomePromises(List<String> values) =>
    values.length == 3 &&
    values.toSet().length == 3 &&
    values.every(welcomePromiseOptions.contains);

class WelcomeRiteProgress {
  const WelcomeRiteProgress(this.stage, [this.promises = const []]);
  final WelcomeRiteStage stage;
  final List<String> promises;

  bool get pending => stage == WelcomeRiteStage.promises ||
      stage == WelcomeRiteStage.character ||
      stage == WelcomeRiteStage.ceremony;

  factory WelcomeRiteProgress.fromProfile(Map<String, dynamic> data) {
    if (data['hasCompletedChildRite'] == true) {
      return const WelcomeRiteProgress(WelcomeRiteStage.complete);
    }
    final marker = data['welcomeRiteStage'];
    if (marker == null) return const WelcomeRiteProgress(WelcomeRiteStage.legacy);
    final raw = data['promises'];
    final values = raw is List ? raw.whereType<String>().toList() : <String>[];
    if (raw is List && raw.length == values.length && validWelcomePromises(values)) {
      if (marker == 'character') {
        return WelcomeRiteProgress(WelcomeRiteStage.character, List.unmodifiable(values));
      }
      if (marker == 'ceremony') {
        return WelcomeRiteProgress(WelcomeRiteStage.ceremony, List.unmodifiable(values));
      }
    }
    return const WelcomeRiteProgress(WelcomeRiteStage.promises);
  }
}
