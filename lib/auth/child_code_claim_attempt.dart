/// Ephemeral same-code claim identity. The access code is never persisted or
/// logged. Once a callable may have committed, do not rotate its anonymous
/// Firebase UID just because the response or later hydration failed.
class ChildCodeClaimAttempt {
  String? _code;
  String? _uid;

  String _normalise(String code) => code.trim().toUpperCase();

  bool reuses(String code, String? currentUid) =>
      currentUid != null && currentUid == _uid && _normalise(code) == _code;

  void requireCompatible(String code, String? currentUid) {
    if (_code != null && currentUid == _uid && !reuses(code, currentUid)) {
      throw const ChildClaimNeedsRetry();
    }
  }

  void begin(String code, String uid) {
    _code = _normalise(code);
    _uid = uid;
  }

  /// Clear only on definitive rejection, completed sign-in or intentional exit.
  void clear() {
    _code = null;
    _uid = null;
  }
}

class ChildClaimNeedsRetry implements Exception {
  const ChildClaimNeedsRetry();
}

class ChildCodeNotRecognised implements Exception {
  const ChildCodeNotRecognised();
}
