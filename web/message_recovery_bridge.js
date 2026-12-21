/* Explicit Dart web bridge. No database is opened until a method is called. */
(function (root) {
  'use strict';
  const store = root.NatterMessageRecovery.createStore();
  root.NatterRecoveryBridge = Object.freeze({
    activate: scope => store.activate(scope),
    save: (scope, json) => store.save(scope, JSON.parse(json)),
    list: async (scope, conversation) => JSON.stringify(await store.list(scope, conversation)),
    remove: (scope, messageId) => store.remove(scope, messageId),
    purgeAll: () => store.purgeAll(),
  });
}(window));
