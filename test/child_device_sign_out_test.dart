import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:natter/auth/child_device_sign_out.dart';

void main() {
  test('local identity is not cleared before server release completes', () async {
    final coordinator = ChildDeviceSignOut();
    final release = Completer<void>();
    var cleared = false;
    final result = coordinator.run(
      release: () => release.future,
      clearLocalSession: () async { cleared = true; },
    );
    expect(cleared, isFalse);
    release.complete();
    expect(await result, isTrue);
    expect(cleared, isTrue);
  });

  test('failed release preserves identity and allows an explicit retry', () async {
    final coordinator = ChildDeviceSignOut();
    var cleared = false;
    Future<void> clear() async { cleared = true; }
    await expectLater(coordinator.run(
      release: () async { throw StateError('offline'); },
      clearLocalSession: clear,
    ), throwsStateError);
    expect(cleared, isFalse);
    expect(await coordinator.run(
      release: () async {},
      clearLocalSession: clear,
    ), isTrue);
    expect(cleared, isTrue);
  });

  test('an overlapping sign-out cannot release or clear twice', () async {
    final coordinator = ChildDeviceSignOut();
    final release = Completer<void>();
    var releaseCount = 0;
    var clearCount = 0;
    Future<void> begin() async {
      releaseCount++;
      await release.future;
    }
    Future<void> clear() async { clearCount++; }
    final first = coordinator.run(release: begin, clearLocalSession: clear);
    expect(await coordinator.run(release: begin, clearLocalSession: clear),
        isFalse);
    expect(releaseCount, 1);
    expect(clearCount, 0);
    release.complete();
    expect(await first, isTrue);
    expect(clearCount, 1);
  });
}
