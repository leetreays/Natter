import 'dart:js_interop';

@JS('NatterRecoveryBridge.activate')
external JSPromise<JSBoolean> _activate(JSString scope);
@JS('NatterRecoveryBridge.save')
external JSPromise<JSBoolean> _save(JSString scope, JSString json);
@JS('NatterRecoveryBridge.list')
external JSPromise<JSString> _list(JSString scope, JSString conversationId);
@JS('NatterRecoveryBridge.remove')
external JSPromise<JSBoolean> _remove(JSString scope, JSString messageId);
@JS('NatterRecoveryBridge.purgeAll')
external JSPromise<JSBoolean> _purgeAll();

Future<bool> activate(String scope) async =>
    (await _activate(scope.toJS).toDart).toDart;
Future<bool> save(String scope, String json) async =>
    (await _save(scope.toJS, json.toJS).toDart).toDart;
Future<String> list(String scope, String conversationId) async =>
    (await _list(scope.toJS, conversationId.toJS).toDart).toDart;
Future<bool> remove(String scope, String messageId) async =>
    (await _remove(scope.toJS, messageId.toJS).toDart).toDart;
Future<void> purgeAll() async { await _purgeAll().toDart; }
