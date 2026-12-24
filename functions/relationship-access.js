'use strict';

const {HttpsError} = require('firebase-functions/v2/https');
const {FieldPath, Timestamp} = require('firebase-admin/firestore');
const {participantMapping} = require('./avatar-projection');

const stages = new Set(['seedling', 'growing', 'strong', 'trusted', 'flourishing']);
// Positive parent policy independent of the stored visibility bit. The
// approval-only friendship_started seed has never been in the parent timeline.
const parentTypes = new Set([
  'friendship_begun', 'friendship_growing', 'reconnected_friendship',
  'one_month_together', 'first_repair_moment', 'recovering_friendship',
  'growing_trust', 'consistent_kindness', 'there_when_it_mattered',
  'trusted_friendship', 'friendship_flourishing',
]);
const pageSize = 12;
const historyLimit = 100;

function denied() {
  return new HttpsError('permission-denied', 'Relationship unavailable.');
}

function validId(value) {
  return typeof value === 'string' && /^[a-zA-Z0-9_-]{1,128}$/.test(value);
}

function childRef(db, parentId, childId) {
  return db.collection('parents').doc(parentId).collection('children').doc(childId);
}

async function selectedChild(db, tx, request) {
  const {auth, data} = request;
  if (!auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  if (auth.token.firebase?.sign_in_provider !== 'password' ||
      !validId(auth.uid) || !validId(data?.childId)) throw denied();
  const child = childRef(db, auth.uid, data.childId);
  const [profile] = await tx.getAll(child, {fieldMask: ['parentId']});
  if (profile.get('parentId') !== auth.uid) throw denied();
  return child;
}

function samePair(ids, expected) {
  return Array.isArray(ids) && ids.length === 2 &&
    ids.every((id, i) => id === expected[i]);
}

// Admin reads bypass rules. Resolve both sides anew in the same consistent
// snapshot as the list page or detail. Never use a friendship as a grant.
async function relationship(db, tx, child, id) {
  const [conversation] = await tx.getAll(db.collection('conversations').doc(id),
      {fieldMask: ['participantParentIds', 'participantChildIds', 'participantNames',
        'friendshipId', 'status', 'blockedByChildIds']});
  const data = conversation.data();
  const pair = participantMapping(data, id);
  if (!pair || !pair.every((p) => validId(p.childId) && validId(p.parentId)) ||
      [...data.participantChildIds].sort().join('_') !== id) throw denied();
  const index = pair.findIndex((p) =>
    p.parentId === child.parent.parent.id && p.childId === child.id);
  if (index < 0) throw denied();

  const peer = pair[1 - index];
  const other = childRef(db, peer.parentId, peer.childId);
  const [peerProfile] = await tx.getAll(other, {fieldMask: ['parentId']});
  if (peerProfile.get('parentId') !== peer.parentId) throw denied();
  const refs = await tx.getAll(child.collection('conversation_refs').doc(id),
      other.collection('conversation_refs').doc(id),
      {fieldMask: ['friendshipId', 'conversationId']});
  if (refs.some((ref) => ref.get('friendshipId') !== id ||
      ref.get('conversationId') !== id)) throw denied();

  const ref = db.collection('friendships').doc(id);
  const [record] = await tx.getAll(ref,
      {fieldMask: ['childIds', 'parentIds', 'status', 'friendshipStage']});
  const names = data.participantNames;
  const stage = record.get('friendshipStage');
  if (record.get('status') !== 'active' || !stages.has(stage) ||
      !samePair(record.get('childIds'), data.participantChildIds) ||
      !samePair(record.get('parentIds'), data.participantParentIds) ||
      !Array.isArray(names) || names.length !== 2 ||
      !names.every((n) => typeof n === 'string' && n.trim() && n.length <= 256)) {
    throw denied();
  }
  return {ref, stage, names, index, childIds: data.participantChildIds};
}

async function getParentFriendships(db, request) {
  return db.runTransaction(async (tx) => {
    const child = await selectedChild(db, tx, request);
    const after = request.data.after;
    if (after !== undefined && !validRelationshipId(after)) throw denied();
    const page = (query) => {
      const ordered = query.orderBy(FieldPath.documentId()).select().limit(pageSize + 1);
      return tx.get(after ? ordered.startAfter(after) : ordered);
    };
    // Cross-check the directory so a missing local reference cannot silently
    // turn a membership failure into an empty list. No preview fields fetched.
    const directory = await page(child.collection('conversation_refs'));
    const canonical = await page(db.collection('conversations')
        .where('participantChildIds', 'array-contains', child.id));
    if (directory.size !== canonical.size ||
        directory.docs.some((doc, i) => doc.id !== canonical.docs[i].id)) throw denied();
    const items = await Promise.all(directory.docs.slice(0, pageSize).map(async (doc) => {
      if (!validRelationshipId(doc.id)) throw denied();
      const {names, index, stage} = await relationship(db, tx, child, doc.id);
      return {friendshipId: doc.id, friendName: names[1 - index], stage};
    }));
    return {items, next: directory.size > pageSize ? items[pageSize - 1].friendshipId : null};
  }, {readOnly: true});
}

function validRelationshipId(value) {
  return typeof value === 'string' && /^[a-zA-Z0-9_-]{3,257}$/.test(value);
}

async function getParentFriendshipJourney(db, request) {
  return db.runTransaction(async (tx) => {
    const child = await selectedChild(db, tx, request);
    const id = request.data.friendshipId;
    if (!validRelationshipId(id)) throw denied();
    const {ref, stage, names, childIds} = await relationship(db, tx, child, id);
    // Eleven once-per-type events today. Allow historical duplicates, but
    // never present a truncated timeline or forward arbitrary document IDs.
    const history = await tx.get(ref.collection('friendship_moments')
        .where('showToParent', '==', true)
        .select('type', 'createdAt', 'conversationId', 'friendshipId', 'participantChildIds')
        .limit(historyLimit + 1));
    if (history.size > historyLimit) {
      throw new HttpsError('resource-exhausted', 'Journey history unavailable.');
    }
    const moments = [];
    for (const doc of history.docs) {
      const row = doc.data();
      if (!parentTypes.has(row.type)) continue;
      // Earlier records may lack duplicate identity fields. Never accept
      // contradictory ones. Event authenticity remains provisional until 2B.3.
      if ((row.friendshipId !== undefined && row.friendshipId !== id) ||
          (row.conversationId !== undefined && row.conversationId !== id) ||
          (row.participantChildIds !== undefined && !samePair(row.participantChildIds, childIds)) ||
          !(row.createdAt instanceof Timestamp)) throw denied();
      moments.push({type: row.type, dateMs: Math.floor(row.createdAt.toMillis())});
    }
    moments.sort((a, b) => b.dateMs - a.dateMs);
    return {names: [names[0], names[1]], stage, moments};
  }, {readOnly: true});
}

module.exports = {getParentFriendships, getParentFriendshipJourney};
