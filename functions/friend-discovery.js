'use strict';

const {HttpsError} = require('firebase-functions/v2/https');
const {FieldValue, Timestamp} = require('firebase-admin/firestore');

const quarterHour = 15 * 60 * 1000;
const day = 24 * 60 * 60 * 1000;

function validId(id) {
  return typeof id === 'string' && /^[A-Za-z0-9_-]{1,128}$/.test(id);
}

function hasName(profile) {
  return profile && typeof profile.name === 'string' && profile.name.trim() !== '';
}

async function linkedSender(tx, ref, uid) {
  const child = (await tx.get(ref)).data();
  if (!child || child.parentId !== ref.parent.parent.id ||
      child.linkedDevice !== true || child.linkedAuthUid !== uid) {
    throw new HttpsError('permission-denied', 'Reconnect your device.');
  }
  return child;
}

// Reserve only admitted attempts. Refusals leave both rolling windows and expiry intact.
// A separate commit survives a rejected request or a retry of the second tx.
async function chargeAttempt(db, sender, uid) {
  const counter = sender.collection('friend_request_limits').doc('current');
  const allowed = await db.runTransaction(async (tx) => {
    await linkedSender(tx, sender, uid);
    const previous = await tx.get(counter);
    const now = previous.readTime.toMillis();
    const attempts = previous.exists ? previous.get('attempts') : [];
    const active = attempts.filter((time) => time > now - day);
    const recent = active.filter((time) => time > now - quarterHour);
    if (recent.length >= 10 || active.length >= 30) return false;
    tx.set(counter, {
      attempts: [...active, now].slice(-30),
      expiresAt: Timestamp.fromMillis(now + day),
    });
    return true;
  });
  if (!allowed) {
    throw new HttpsError('resource-exhausted', 'Please try again later.');
  }
}

function unavailable() {
  return new HttpsError('not-found', 'Check the code and try again.');
}

async function createFriendRequest(db, request) {
  const auth = request.auth;
  if (!auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const {requesterParentId, requesterChildId, targetFriendCode} = request.data || {};
  if (auth.token.firebase?.sign_in_provider !== 'anonymous' ||
      auth.uid === requesterParentId ||
      !validId(requesterParentId) || !validId(requesterChildId)) {
    throw new HttpsError('permission-denied', 'Reconnect your device.');
  }
  if (typeof targetFriendCode !== 'string' ||
      !/^[a-zA-Z]{3}-[0-9]{4}$/.test(targetFriendCode.trim())) {
    throw new HttpsError('invalid-argument', 'Check the code and try again.');
  }
  const code = targetFriendCode.trim().toUpperCase();
  const sender = db.collection('parents').doc(requesterParentId)
      .collection('children').doc(requesterChildId);
  await chargeAttempt(db, sender, auth.uid);

  return db.runTransaction(async (tx) => {
    const requester = await linkedSender(tx, sender, auth.uid);
    const index = (await tx.get(db.collection('child_friend_codes').doc(code))).data();
    if (!index || index.friendCode !== code || !validId(index.parentId) ||
        !validId(index.childId)) throw unavailable();

    const recipientParentId = index.parentId;
    const recipientChildId = index.childId;
    const target = db.collection('parents').doc(recipientParentId)
        .collection('children').doc(recipientChildId);
    const recipient = (await tx.get(target)).data();
    // Legacy index names are never trusted. Recipients can be off-device.
    if (!hasName(requester) || !hasName(recipient) ||
        recipient.parentId !== recipientParentId || recipient.friendCode !== code) {
      throw unavailable();
    }
    if (sender.isEqual(target)) {
      throw new HttpsError('failed-precondition', 'That code is yours.', 'self');
    }
    if (requesterChildId === recipientChildId) throw unavailable();

    const participantChildIds = [requesterChildId, recipientChildId];
    const id = [...participantChildIds].sort().join('_');
    const ref = db.collection('friend_requests').doc(id);
    const [existing, conversation, friendship] = await tx.getAll(ref,
        db.collection('conversations').doc(id), db.collection('friendships').doc(id));
    if (existing.exists) {
      const old = existing.data();
      const same = old.requesterChildId === requesterChildId &&
        old.requesterParentId === requesterParentId &&
        old.recipientChildId === recipientChildId &&
        old.recipientParentId === recipientParentId;
      const reverse = old.requesterChildId === recipientChildId &&
        old.requesterParentId === recipientParentId &&
        old.recipientChildId === requesterChildId &&
        old.recipientParentId === requesterParentId;
      if ((!same && !reverse) || conversation.data()?.blockedByChildIds?.length) {
        throw unavailable();
      }
      if (old.status === 'pending' && !conversation.exists && !friendship.exists) {
        throw new HttpsError('already-exists', 'Already waiting for approval.', 'pending');
      }
      if (old.status === 'approved' && conversation.exists) {
        throw new HttpsError('already-exists', 'Already connected.', 'connected');
      }
      throw unavailable();
    }
    // Never infer permission from client-writable relationship history.
    if (conversation.exists || friendship.exists) throw unavailable();

    tx.create(ref, {
      status: 'pending',
      requesterParentId,
      requesterChildId,
      requesterChildName: requester.name.trim(),
      recipientParentId,
      recipientChildId,
      recipientChildName: recipient.name.trim(),
      participantChildIds,
      participantParentIds: [requesterParentId, recipientParentId],
      createdAt: FieldValue.serverTimestamp(),
      respondedAt: null,
      respondedByParentId: null,
    });
    return {ok: true, recipientChildName: recipient.name.trim()};
  });
}

module.exports = {createFriendRequest};
