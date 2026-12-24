'use strict';

const {HttpsError} = require('firebase-functions/v2/https');
const {FieldValue} = require('firebase-admin/firestore');

function denied() {
  return new HttpsError('permission-denied', 'Request unavailable.');
}

function ineligible() {
  return new HttpsError('failed-precondition', 'This introduction cannot be approved.');
}

function validId(value, max = 128) {
  return typeof value === 'string' && value.length <= max &&
    /^[A-Za-z0-9_-]+$/.test(value) && !/^__.*__$/.test(value);
}

function compatiblePair(actual, expected) {
  return actual === undefined || (Array.isArray(actual) && actual.length === 2 &&
    actual.every((id, i) => id === expected[i]));
}

async function childProfile(db, tx, parentId, childId) {
  const ref = db.collection('parents').doc(parentId).collection('children').doc(childId);
  const [snapshot] = await tx.getAll(ref, {fieldMask: ['parentId', 'childId', 'role', 'name']});
  const profile = snapshot.data();
  if (!profile || profile.parentId !== parentId ||
      (profile.childId !== undefined && profile.childId !== childId) ||
      (profile.role !== undefined && profile.role !== 'child')) return null;
  return {ref, name: typeof profile.name === 'string' ? profile.name.trim() : ''};
}

function relationshipRefs(db, profiles, id) {
  return {
    friendship: db.collection('friendships').doc(id),
    conversation: db.collection('conversations').doc(id),
    directory: profiles.map(({ref}) => ref.collection('conversation_refs').doc(id)),
  };
}

async function checkUnused(db, tx, profiles, childIds, id) {
  // Older relationship permissions recognise either path order. Check both
  // before creating anything, even if only a child reference survives.
  const reverse = [...childIds].sort().reverse().join('_');
  const paths = [...new Set([id, reverse])].map((key) => relationshipRefs(db, profiles, key));
  const roots = paths.flatMap(({friendship, conversation, directory}) =>
    [friendship, conversation, ...directory]);
  if (reverse !== id) roots.push(db.collection('friend_requests').doc(reverse));
  const snapshots = await tx.getAll(...roots, {fieldMask: ['createdAt']});
  if (snapshots.some((snapshot) => snapshot.exists)) throw ineligible();

  // Deleting a root does not delete descendants. Probe only document IDs.
  // Also detect an existing pair stored under an unexpected legacy ID.
  const pairs = [childIds, [...childIds].reverse()];
  const probes = [
    db.collection('conversations').where('participantChildIds', 'in', pairs),
    db.collection('friendships').where('childIds', 'in', pairs),
  ];
  for (const {friendship, conversation} of paths) {
    probes.push(friendship.collection('friendship_moments'));
    for (const name of ['messages', 'meaningful_moments', 'typing', 'read_state', 'avatar_views']) {
      probes.push(conversation.collection(name));
    }
  }
  const results = await Promise.all(probes.map((query) => tx.get(query.select().limit(1))));
  if (results.some((result) => !result.empty)) throw ineligible();
  return paths[0];
}

async function createRelationship(db, tx, id, data, recipient) {
  const {requesterParentId, requesterChildId, recipientParentId, recipientChildId} = data;
  const childIds = [requesterChildId, recipientChildId];
  const parentIds = [requesterParentId, recipientParentId];
  if (!validId(requesterParentId) || !validId(requesterChildId) ||
      requesterChildId === recipientChildId || [...childIds].sort().join('_') !== id ||
      !compatiblePair(data.participantChildIds, childIds) ||
      !compatiblePair(data.participantParentIds, parentIds)) throw ineligible();

  const requester = await childProfile(db, tx, requesterParentId, requesterChildId);
  const profiles = [requester, recipient];
  if (profiles.some((child) => !child?.name || child.name.length > 256)) throw ineligible();

  const {friendship, conversation, directory} = await checkUnused(db, tx, profiles, childIds, id);
  const createdAt = FieldValue.serverTimestamp();
  // Preserve the existing schema without copying legacy request codes or names.
  tx.create(friendship, {
    childIds, parentIds,
    children: {
      [requesterChildId]: {parentId: requesterParentId, name: requester.name, friendCode: ''},
      [recipientChildId]: {parentId: recipientParentId, name: recipient.name, friendCode: ''},
    },
    status: 'active',
    friendshipHealth: 0,
    friendshipStage: 'seedling',
    lastFriendshipStage: 'seedling',
    blockedByChildIds: [],
    blockedAtByChildId: {},
    createdAt,
  });
  tx.create(friendship.collection('friendship_moments').doc(), {
    type: 'friendship_started',
    fromStage: '',
    toStage: 'seedling',
    title: 'Seedling Friendship',
    description: 'This friendship has begun.',
    createdAt,
  });
  tx.create(conversation, {
    friendshipId: id,
    participantChildIds: childIds,
    participantParentIds: parentIds,
    participantNames: [requester.name, recipient.name],
    status: 'active',
    blockedByChildIds: [],
    createdAt,
    lastMessage: '',
    lastMessageSenderChildId: null,
    lastMessageAt: null,
  });
  for (const ref of directory) {
    tx.create(ref, {conversationId: id, friendshipId: id, createdAt});
  }
}

async function decideFriendRequest(db, request, decision) {
  const {auth} = request;
  if (!auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  if (auth.token.firebase?.sign_in_provider !== 'password' || !validId(auth.uid)) throw denied();
  const id = request.data?.requestId;
  if (!validId(id, 257)) throw new HttpsError('invalid-argument', 'Invalid request ID.');
  const ref = db.collection('friend_requests').doc(id);
  return db.runTransaction(async (tx) => {
    const data = (await tx.get(ref)).data();
    // Give outsiders the same answer for missing, pending and closed requests.
    if (!data || data.recipientParentId !== auth.uid || !validId(data.recipientChildId)) {
      throw denied();
    }
    const recipient = await childProfile(db, tx, auth.uid, data.recipientChildId);
    if (!recipient) throw denied();
    if (data.status !== 'pending' || data.respondedAt != null || data.respondedByParentId != null) {
      throw new HttpsError('failed-precondition', 'This request is no longer pending.', 'closed');
    }

    // The receiving parent can still decline an ineligible introduction.
    // Declining never opens, modifies or blocks an established relationship.
    if (decision === 'approved') await createRelationship(db, tx, id, data, recipient);
    tx.update(ref, {
      status: decision,
      respondedAt: FieldValue.serverTimestamp(),
      respondedByParentId: auth.uid,
    });
    return decision === 'approved' ? {ok: true, friendshipId: id, conversationId: id} : {ok: true};
  });
}

module.exports = {decideFriendRequest};
