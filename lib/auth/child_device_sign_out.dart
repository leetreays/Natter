/// Do not discard the local child identity until the device release succeeds.
/// The release callback must use a server-confirmed, identity-checked operation.
class ChildDeviceSignOut {
  bool _inProgress = false;

  Future<bool> run({
    required Future<void> Function() release,
    required Future<void> Function() clearLocalSession,
  }) async {
    if (_inProgress) return false;
    _inProgress = true;
    try {
      await release();
      await clearLocalSession();
      return true;
    } finally {
      _inProgress = false;
    }
  }
}

const childSignOutRetryMessage =
    'Natter couldn’t finish signing out. Reconnect and try again. '
    'If you still need help, ask your parent.';
