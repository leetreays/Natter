import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import '../lib/avatar/retrying_chat_document.dart';

Future<void> flush() => Future<void>.delayed(Duration.zero);

void main() {
  test('only a settled authorised empty list is a genuine empty state', () {
    expect(const ChatListLoadState<String>(conversations: []).isConfirmedEmpty, isTrue);
    expect(const ChatListLoadState<String>(conversations: [], checking: true).isConfirmedEmpty, isFalse);
    expect(const ChatListLoadState<String>(conversations: [], unavailable: true).isConfirmedEmpty, isFalse);
    expect(const ChatListLoadState<String>(conversations: ['confirmed'], checking: true).isConfirmedEmpty, isFalse);
  });

  test('a denied listener reports error then recovers through a new subscription', () async {
    final sources = <StreamController<String>>[];
    final events = <String>[];
    final subscription = retryingChatDocumentStream<String>(
      watch: () {
        final source = StreamController<String>();
        sources.add(source);
        return source.stream;
      },
      isConfirmed: (value) => value == 'server',
      retryable: (error) => error == 'permission-denied',
      isCurrent: () => true,
      delays: const [Duration.zero],
    ).listen(events.add, onError: (Object error) => events.add('error:$error'));
    try {
      sources.single.add('cache');
      sources.single.addError('permission-denied');
      await flush();
      await flush();
      expect(sources, hasLength(2));
      expect(events, ['cache', 'error:permission-denied']);
      sources.last.add('server');
      await flush();
      expect(events.last, 'server');
      sources.last.addError('permission-denied');
      await flush();
      await flush();
      expect(sources, hasLength(3), reason: 'server confirmation resets budget');
    } finally {
      await subscription.cancel();
      for (final source in sources) {
        await source.close();
      }
    }
  });

  test('cached events cannot reset the retry budget', () async {
    final sources = <StreamController<String>>[];
    final errors = <Object>[];
    final decisions = <bool>[];
    final subscription = retryingChatDocumentStream<String>(
      watch: () {
        final source = StreamController<String>();
        sources.add(source);
        return source.stream;
      },
      isConfirmed: (value) => value == 'server',
      retryable: (_) => true,
      isCurrent: () => true,
      onRetryDecision: decisions.add,
      delays: const [Duration.zero],
    ).listen((_) {}, onError: (Object error) => errors.add(error));
    try {
      sources.single.addError('denied');
      await flush();
      await flush();
      sources.last.add('cache');
      sources.last.addError('denied');
      await flush();
      await flush();
      expect(sources, hasLength(2));
      expect(errors, ['denied', 'denied']);
      expect(decisions, [true, false],
          reason: 'the final denial must end the checking state');
    } finally {
      await subscription.cancel();
      for (final source in sources) {
        await source.close();
      }
    }
  });

  test('cancelling or changing account prevents a scheduled retry', () async {
    for (final cancel in [true, false]) {
      var current = true;
      var attachments = 0;
      final source = StreamController<String>();
      final errorSeen = Completer<void>();
      final subscription = retryingChatDocumentStream<String>(
        watch: () {
          attachments++;
          return source.stream;
        },
        isConfirmed: (_) => true,
        retryable: (_) => true,
        isCurrent: () => current,
        delays: const [Duration(milliseconds: 20)],
      ).listen((_) {}, onError: (Object error) => errorSeen.complete());
      source.addError('denied');
      await errorSeen.future;
      if (cancel) {
        await subscription.cancel();
      } else {
        current = false;
      }
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(attachments, 1);
      if (!cancel) await subscription.cancel();
      await source.close();
    }
  });
}
