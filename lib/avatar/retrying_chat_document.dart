import 'dart:async';

/// Reattach a failed document listener a bounded number of times. Errors
/// are always delivered immediately so callers can discard inaccessible data.
/// Only a confirmed server event resets the retry budget; cached events do not.
Stream<T> retryingChatDocumentStream<T>({
  required Stream<T> Function() watch,
  required bool Function(T) isConfirmed,
  required bool Function(Object) retryable,
  required bool Function() isCurrent,
  List<Duration> delays = const [
    Duration(milliseconds: 300),
    Duration(seconds: 1),
    Duration(seconds: 3),
  ],
}) {
  late StreamController<T> output;
  StreamSubscription<T>? source;
  Timer? timer;
  var attempt = 0;
  var generation = 0;
  var stopped = false;

  void attach() {
    if (stopped || !isCurrent()) return;
    final token = ++generation;
    source = watch().listen(
      (value) {
        if (stopped || token != generation || !isCurrent()) return;
        if (isConfirmed(value)) attempt = 0;
        output.add(value);
      },
      onError: (Object error, StackTrace stack) {
        if (stopped || token != generation || !isCurrent()) return;
        ++generation;
        final old = source;
        source = null;
        if (old != null) unawaited(old.cancel());
        output.addError(error, stack);
        if (retryable(error) && attempt < delays.length) {
          timer = Timer(delays[attempt++], attach);
        }
      },
      onDone: () {
        if (!stopped && token == generation) unawaited(output.close());
      },
    );
  }

  output = StreamController<T>(
    onListen: attach,
    onCancel: () async {
      stopped = true;
      ++generation;
      timer?.cancel();
      await source?.cancel();
    },
  );
  return output.stream;
}
