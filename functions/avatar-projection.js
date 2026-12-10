'use strict';

const COLOURS = Object.freeze({
  brim: ['violet', 'blue', 'mint'],
  zeev: ['blue', 'emerald', 'coral'],
  lumo: ['sapphire', 'amethyst', 'amber'],
  pixl: ['moongold', 'rosewood', 'midnight'],
  miri: ['blush', 'lilac', 'apricot'],
  croft: ['moss', 'earth', 'lantern'],
});
const FIELDS = ['version', 'character', 'colourway', 'expression', 'accessory'];
const EXPRESSIONS = ['friendly', 'playful', 'cheeky'];
const ACCESSORIES = ['none', 'scarf', 'satchel'];

function validId(value) {
  return typeof value === 'string' && value.length > 0 &&
      value.length <= 1500 && value !== '.' && value !== '..' &&
      !value.includes('/') && !value.includes('\0');
}

// Copy only the five whitelisted scalar fields, never arbitrary profile data.
function safeSelection(value) {
  if (!value || typeof value !== 'object' || Array.isArray(value) ||
      Object.keys(value).length !== FIELDS.length ||
      !FIELDS.every((key) => Object.prototype.hasOwnProperty.call(value, key)) ||
      value.version !== 1 ||
      !FIELDS.slice(1).every((key) => typeof value[key] === 'string') ||
      !Object.prototype.hasOwnProperty.call(COLOURS, value.character) ||
      !COLOURS[value.character].includes(value.colourway) ||
      !EXPRESSIONS.includes(value.expression) ||
      !ACCESSORIES.includes(value.accessory)) {
    return null;
  }
  return {
    version: 1, character: value.character, colourway: value.colourway,
    expression: value.expression, accessory: value.accessory,
  };
}

function participantMapping(conversation, conversationId) {
  if (!conversation || conversation.friendshipId !== conversationId ||
      conversation.status !== 'active' ||
      !Array.isArray(conversation.participantChildIds) ||
      !Array.isArray(conversation.participantParentIds) ||
      conversation.participantChildIds.length !== 2 ||
      conversation.participantParentIds.length !== 2 ||
      !conversation.participantChildIds.every(validId) ||
      !conversation.participantParentIds.every(validId) ||
      conversation.participantChildIds[0] === conversation.participantChildIds[1] ||
      (conversation.blockedByChildIds !== undefined &&
        (!Array.isArray(conversation.blockedByChildIds) ||
          conversation.blockedByChildIds.some((id) =>
            !conversation.participantChildIds.includes(id)) ||
          new Set(conversation.blockedByChildIds).size !==
            conversation.blockedByChildIds.length))) return null;
  return conversation.participantChildIds.map((childId, index) => ({
    childId, parentId: conversation.participantParentIds[index],
  }));
}

class AvatarProjectionDenied extends Error {}

// Re-read current data in the transaction: delayed or duplicated events
// cannot publish an older character or resurrect a revoked friendship.
// A callable invocation must first prove current linked-child membership.
async function syncFriendAvatarProjection(db, conversationId, {viewerUid} = {}) {
  if (!validId(conversationId)) throw new AvatarProjectionDenied();
  const conversationRef = db.collection('conversations').doc(conversationId);
  const projectionRef = conversationRef.collection('avatar_views').doc('current');
  return db.runTransaction(async (tx) => {
    const conversation = await tx.get(conversationRef);
    const participants = participantMapping(conversation.data(), conversationId);
    if (!participants) {
      if (viewerUid !== undefined) throw new AvatarProjectionDenied();
      tx.delete(projectionRef);
      return;
    }
    const profiles = participants.map(({parentId, childId}) =>
      db.collection('parents').doc(parentId).collection('children').doc(childId));
    const refs = profiles.map((profile) =>
      profile.collection('conversation_refs').doc(conversationId));
    const snapshots = await tx.getAll(...profiles, ...refs, projectionRef);
    const profileData = snapshots.slice(0, 2).map((snap) => snap.data());
    const validRefs = snapshots.slice(2, 4).every((snap) =>
      snap.exists && snap.data().conversationId === conversationId &&
      snap.data().friendshipId === conversationId);
    const linked = viewerUid === undefined || profileData.some((profile, index) =>
      profile && profile.linkedAuthUid === viewerUid &&
      participants[index].parentId !== viewerUid);
    if (!linked || !validRefs || profileData.some((profile) => !profile)) {
      if (viewerUid !== undefined) throw new AvatarProjectionDenied();
      tx.delete(projectionRef);
      return;
    }
    // A block is a quiet pause, not revocation. Preserve the exact last
    // published view (including its absence). Never seed, refresh, or
    // delete a view merely because either participant has blocked.
    // The transaction reads the conversation, so a concurrent block forces
    // an in-flight publication to retry against the new state.
    if ((conversation.data().blockedByChildIds || []).length > 0) return;
    const data = {
      version: 1,
      selections: Object.fromEntries(participants.map(({childId}, index) =>
        [childId, safeSelection(profileData[index].avatarSelection)])),
    };
    const existing = snapshots[4].data();
    // Avoid unnecessary writes on a bootstrap if the projection is current.
    const unchanged = existing && existing.version === 1 &&
      Object.keys(existing).length === 2 && existing.selections &&
      Object.keys(existing.selections).length === 2 &&
      participants.every(({childId}) =>
        JSON.stringify(safeSelection(existing.selections[childId])) ===
          JSON.stringify(data.selections[childId]) &&
        (data.selections[childId] !== null ||
          existing.selections[childId] === null));
    if (!unchanged) tx.set(projectionRef, data);
  });
}

module.exports = {
  safeSelection, participantMapping, syncFriendAvatarProjection,
  AvatarProjectionDenied,
};
