/* Natter's narrow recovery store. No Firestore history cache or plaintext
 * fallback. The caller must establish the child's authenticated session
 * before activating a scope; browser storage is not an auth boundary.
 */
(function (root) {
  'use strict';

  const DAY_MS = 24 * 60 * 60 * 1000;
  const MAX_RECORDS = 40;
  const DEFAULT_DB = 'natter-message-recovery-v1';
  const ID = /^[A-Za-z0-9_-]{1,150}$/;

  function assertScope(scope) {
    let ids;
    try { ids = JSON.parse(scope); } catch (_) { throw Error('Invalid recovery scope'); }
    if (!Array.isArray(ids) || ids.length !== 3 ||
        ids.some(id => typeof id !== 'string' || !ID.test(id)) ||
        JSON.stringify(ids) !== scope) throw Error('Invalid recovery scope');
    return scope;
  }
  function assertMessage(message) {
    if (!message || typeof message.messageId !== 'string' ||
        !ID.test(message.messageId) || typeof message.conversationId !== 'string' ||
        !ID.test(message.conversationId) || typeof message.text !== 'string' ||
        !message.text.trim() || message.text.length > 10000) {
      throw Error('Invalid recovery message');
    }
    return {messageId: message.messageId, conversationId: message.conversationId,
      text: message.text};
  }
  function isExpired(row, now) {
    return !Number.isFinite(row.expiresAt) || row.expiresAt <= now;
  }
  function associatedData(scope, row) {
    return new TextEncoder().encode(JSON.stringify([
      1, scope, row.id, row.epoch, row.expiresAt,
    ]));
  }
  async function encryptMessage(crypto, owner, message, expiresAt) {
    const clean = assertMessage(message);
    const iv = crypto.getRandomValues(new Uint8Array(12));
    const row = {id: clean.messageId, epoch: owner.epoch, expiresAt, iv};
    const bytes = new TextEncoder().encode(JSON.stringify(clean));
    row.ciphertext = await crypto.subtle.encrypt({
      name: 'AES-GCM', iv, additionalData: associatedData(owner.scope, row),
    }, owner.key, bytes);
    return row;
  }
  async function decryptMessage(crypto, owner, row) {
    if (row.epoch !== owner.epoch) throw Error('Recovery key changed');
    const plain = await crypto.subtle.decrypt({
      name: 'AES-GCM', iv: row.iv, additionalData: associatedData(owner.scope, row),
    }, owner.key, row.ciphertext);
    const message = assertMessage(JSON.parse(new TextDecoder('utf-8', {
      fatal: true,
    }).decode(plain)));
    if (message.messageId !== row.id) throw Error('Recovery ID mismatch');
    return message;
  }
  async function newOwner(crypto, scope) {
    const key = await crypto.subtle.generateKey(
      {name: 'AES-GCM', length: 256}, false, ['encrypt', 'decrypt']);
    const epoch = Array.from(crypto.getRandomValues(new Uint8Array(16)),
      n => n.toString(16).padStart(2, '0')).join('');
    return {scope: assertScope(scope), epoch, key};
  }

  function createStore({
    indexedDB = root.indexedDB, crypto = root.crypto,
    dbName = DEFAULT_DB, now = Date.now,
  } = {}) {
    let opening;
    function open() {
      if (!indexedDB || !crypto || !crypto.subtle) {
        return Promise.reject(Error('Private recovery storage unavailable'));
      }
      if (!opening) {
        opening = new Promise((resolve, reject) => {
          let blocked = false;
          const request = indexedDB.open(dbName, 1);
          request.onupgradeneeded = () => {
            const db = request.result;
            db.createObjectStore('owner');
            db.createObjectStore('pending', {keyPath: 'id'});
          };
          request.onblocked = () => {
            blocked = true;
            reject(Error('Recovery database blocked'));
          };
          request.onerror = () => reject(Error('Recovery database unavailable'));
          request.onsuccess = () => {
            const db = request.result;
            if (blocked) { db.close(); return; }
            db.onversionchange = () => { db.close(); opening = undefined; };
            resolve(db);
          };
        }).catch(error => { opening = undefined; throw error; });
      }
      return opening;
    }

    // Schedule all IDB operations within request callbacks; no crypto awaits
    // inside a transaction (especially important for Safari's auto-commit).
    async function transaction(mode, body) {
      const db = await open();
      return new Promise((resolve, reject) => {
        const tx = db.transaction(['owner', 'pending'], mode);
        let value;
        let failure;
        const finish = result => { value = result; };
        const fail = error => {
          failure = error;
          try { tx.abort(); } catch (_) { reject(error); }
        };
        tx.oncomplete = () => resolve(value);
        tx.onabort = () => reject(failure || Error('Recovery transaction aborted'));
        tx.onerror = () => { failure ||= Error('Recovery transaction failed'); };
        try {
          body(tx.objectStore('owner'), tx.objectStore('pending'), finish, fail);
        } catch (error) { fail(error); }
      });
    }
    function withOwner(owners, callback, fail) {
      const req = owners.get('current');
      req.onsuccess = () => {
        try { callback(req.result); } catch (error) { fail(error); }
      };
    }
    function withRows(rows, callback, fail) {
      const req = rows.getAll();
      req.onsuccess = () => {
        try { callback(req.result); } catch (error) { fail(error); }
      };
    }
    function prune(rows, records, clock) {
      const active = [];
      for (const row of records) {
        if (isExpired(row, clock)) rows.delete(row.id);
        else active.push(row);
      }
      return active;
    }
    function readOwner() {
      return transaction('readonly', (owners, _rows, finish, fail) =>
        withOwner(owners, finish, fail));
    }
    function matches(owner, scope, epoch) {
      return Boolean(owner && owner.scope === scope &&
        (epoch === undefined || owner.epoch === epoch));
    }

    // Activate only after application-layer server-confirmed ownership.
    // A new authorised scope atomically destroys the previous key and rows.
    async function activate(scope) {
      assertScope(scope);
      const current = await readOwner();
      const candidate = matches(current, scope) ? current : await newOwner(crypto, scope);
      return transaction('readwrite', (owners, rows, finish, fail) =>
        withOwner(owners, owner => {
          if (matches(owner, scope)) {
            withRows(rows, records => {
              prune(rows, records, now());
              finish(true);
            }, fail);
          } else {
            // A same-scope key fetched before revocation may not be
            // reinstalled. Caller must re-authorise and activate again.
            if (candidate === current ||
                (current ? !matches(owner, current.scope, current.epoch) : owner)) {
              finish(false); return;
            }
            rows.clear();
            owners.put(candidate, 'current');
            finish(true);
          }
        }, fail));
    }

    // An existing key is required. Saving never creates a new owner after a
    // sign-out or silently extends a previously submitted message's lifetime.
    async function save(scope, message) {
      assertScope(scope);
      const clean = assertMessage(message);
      const owner = await readOwner();
      if (!matches(owner, scope)) return false;
      const row = await encryptMessage(crypto, owner, clean, now() + DAY_MS);
      return transaction('readwrite', (owners, rows, finish, fail) =>
        withOwner(owners, current => {
          if (!matches(current, scope, owner.epoch)) { finish(false); return; }
          withRows(rows, records => {
            // Never refresh the retention of an existing ID, including
            // one that just expired. Do not replace earlier content.
            const existing = records.some(item => item.id === row.id);
            const active = prune(rows, records, now());
            if (existing || active.length >= MAX_RECORDS || isExpired(row, now())) {
              finish(false); return;
            }
            rows.add(row);
            finish(true);
          }, fail);
        }, fail));
    }

    async function list(scope, conversationId) {
      assertScope(scope);
      if (typeof conversationId !== 'string' || !ID.test(conversationId)) {
        throw Error('Invalid recovery conversation');
      }
      const snapshot = await transaction('readwrite', (owners, rows, finish, fail) =>
        withOwner(owners, owner => {
          if (!matches(owner, scope)) { finish(null); return; }
          withRows(rows, records => finish({
            owner, rows: prune(rows, records, now()),
          }), fail);
        }, fail));
      if (!snapshot) return [];
      const output = [];
      for (const row of snapshot.rows) {
        if (isExpired(row, now())) continue;
        const message = await decryptMessage(crypto, snapshot.owner, row);
        if (message.conversationId === conversationId) {
          output.push({...message, expiresAt: row.expiresAt});
        }
      }
      // Do not return old-scope plaintext after a concurrent purge/switch.
      const current = await readOwner();
      if (!matches(current, scope, snapshot.owner.epoch)) return [];
      return output.filter(message => message.expiresAt > now())
        .sort((a, b) => a.expiresAt - b.expiresAt);
    }

    async function remove(scope, messageId) {
      assertScope(scope);
      if (typeof messageId !== 'string' || !ID.test(messageId)) {
        throw Error('Invalid recovery ID');
      }
      return transaction('readwrite', (owners, rows, finish, fail) =>
        withOwner(owners, owner => {
          if (!matches(owner, scope)) { finish(false); return; }
          rows.delete(messageId);
          finish(true);
        }, fail));
    }

    // Sign-out and authorised switching can erase the owner key and all
    // pending ciphertext in the same transaction.
    function purge(scope) {
      assertScope(scope);
      return transaction('readwrite', (owners, rows, finish, fail) =>
        withOwner(owners, owner => {
          if (!matches(owner, scope)) { finish(false); return; }
          owners.clear();
          rows.clear();
          finish(true);
        }, fail));
    }

    // Explicit account exit/switch, including a new parent sign-in. No data
    // is returned to the caller; clear key and ciphertext atomically.
    function purgeAll() {
      return transaction('readwrite', (owners, rows, finish) => {
        owners.clear();
        rows.clear();
        finish(true);
      });
    }

    async function close() {
      if (!opening) return;
      const db = await opening;
      db.close();
      opening = undefined;
    }

    return Object.freeze({activate, save, list, remove, purge, purgeAll, close});
  }

  const api = Object.freeze({
    createStore, DEFAULT_DB, DAY_MS, MAX_RECORDS,
    // Crypto helpers are exported for deterministic tests; they do not
    // expose an existing browser key or any live record.
    assertScope, assertMessage, isExpired, newOwner, encryptMessage, decryptMessage,
  });
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.NatterMessageRecovery = api;
}(typeof globalThis !== 'undefined' ? globalThis : window));
