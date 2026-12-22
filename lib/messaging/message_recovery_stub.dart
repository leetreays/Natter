// Web recovery is deliberately opt-in; no plaintext native fallback.
Future<bool> activate(String scope) async => false;
Future<bool> save(String scope, String json) async => false;
Future<String> list(String scope, String conversationId) async => '[]';
Future<bool> remove(String scope, String messageId) async => false;
Future<void> purgeAll() async {}
