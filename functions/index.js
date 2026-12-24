const {onCall, HttpsError} = require('firebase-functions/v2/https');
const {onDocumentCreated, onDocumentWritten} =
  require('firebase-functions/v2/firestore');
const {setGlobalOptions} = require('firebase-functions/v2');
const admin = require('firebase-admin');

admin.initializeApp();

// Keep defaults simple and explicit.
setGlobalOptions({
  region: 'europe-west2',
  memory: '256MiB',
  timeoutSeconds: 30,
});

const db = admin.firestore();
const {safeSelection, syncFriendAvatarProjection, AvatarProjectionDenied} =
  require('./avatar-projection');

// Existing approved conversations are hydrated on demand. The callable
// returns no private profile data and cannot publish for an unrelated caller.
exports.refreshFriendAvatarProjection = onCall(async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  try {
    await syncFriendAvatarProjection(db, request.data && request.data.conversationId,
        {viewerUid: request.auth.uid});
    return {ok: true};
  } catch (error) {
    if (error instanceof AvatarProjectionDenied) {
      throw new HttpsError('permission-denied', 'Avatar not available.');
    }
    throw error;
  }
});

// Publish only on identity changes, not message, guidance or unread activity.
// Current server-owned conversation references are the fan-out authority.
exports.syncChildFriendAvatars = onDocumentWritten({
  document: 'parents/{parentId}/children/{childId}',
  retry: true, timeoutSeconds: 120,
}, async (event) => {
  const before = event.data.before.data();
  const after = event.data.after.data();
  if (before && after &&
      JSON.stringify(safeSelection(before.avatarSelection)) ===
        JSON.stringify(safeSelection(after.avatarSelection))) return;
  const {parentId, childId} = event.params;
  const refs = await db.collection('parents').doc(parentId)
      .collection('children').doc(childId).collection('conversation_refs').get();
  // Bound simultaneous transactions to avoid contention on large friend lists.
  for (let offset = 0; offset < refs.docs.length; offset += 10) {
    await Promise.all(refs.docs.slice(offset, offset + 10).map((ref) =>
      syncFriendAvatarProjection(db, ref.id)));
  }
});

// Blocking freezes the last shared view; unblocking resumes publication.
// Approval seeds the view and permanent removal revokes it.
exports.syncConversationFriendAvatars = onDocumentWritten({
  document: 'conversations/{conversationId}',
  retry: true,
}, async (event) => {
  const before = event.data.before.data();
  const after = event.data.after.data();
  const relevant = (data) => data && [
    data.status, data.friendshipId, data.participantChildIds,
    data.participantParentIds, data.blockedByChildIds,
  ];
  if (before && after &&
      JSON.stringify(relevant(before)) === JSON.stringify(relevant(after))) return;
  await syncFriendAvatarProjection(db, event.params.conversationId);
});

// A removed server-owned reference must not leave a readable avatar view.
exports.syncFriendAvatarMembership = onDocumentWritten({
  document: 'parents/{parentId}/children/{childId}/conversation_refs/{conversationId}',
  retry: true,
}, async (event) => {
  const before = event.data.before.data();
  const after = event.data.after.data();
  if (before && after && before.conversationId === after.conversationId &&
      before.friendshipId === after.friendshipId) return;
  await syncFriendAvatarProjection(db, event.params.conversationId);
});

const {ProjectionValidationError, processMessageProjection,
  processReadStateProjection} = require('./projection');

function handleProjectionError(error, metadata) {
  if (!(error instanceof ProjectionValidationError)) throw error;
  console.error('Projection event ignored', {...metadata, reason: error.message});
}

exports.projectConversationMessage = onDocumentCreated(
    'conversations/{conversationId}/messages/{messageId}', async (event) => {
      const {conversationId, messageId} = event.params;
      try {
        await processMessageProjection(db, conversationId, messageId,
            event.data.data());
      } catch (error) {
        handleProjectionError(error, {eventType: 'message-created',
          conversationId, messageId});
      }
    });

exports.projectConversationReadState = onDocumentWritten(
    'conversations/{conversationId}/read_state/{childId}', async (event) => {
      const {conversationId, childId} = event.params;
      if (!event.data.after.exists) {
        console.info('Read-state deletion ignored', {conversationId, childId});
        return;
      }
      try {
        await processReadStateProjection(db, conversationId, childId,
            event.data.after.data());
      } catch (error) {
        handleProjectionError(error, {eventType: 'read-state-written',
          conversationId, childId});
      }
    });

exports.claimChildAccessCode = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'You must be signed in.');
  }

  const provider = request.auth.token.firebase &&
    request.auth.token.firebase.sign_in_provider;
  if (provider !== 'anonymous') {
    throw new HttpsError(
        'permission-denied',
        'Child access codes may only be claimed by an anonymous child session.',
    );
  }

  const accessCode = String(
      (request.data && request.data.accessCode) || '',
  ).trim().toUpperCase();

  if (!accessCode) {
    throw new HttpsError('invalid-argument', 'accessCode is required.');
  }

  return db.runTransaction(async (transaction) => {
    const codeRef = db.collection('child_access_codes').doc(accessCode);
    const codeSnap = await transaction.get(codeRef);

    if (!codeSnap.exists) {
      throw new HttpsError('not-found', 'Child access code not found.');
    }

    const codeData = codeSnap.data() || {};
    const parentId = String(codeData.parentId || '').trim();
    const childId = String(codeData.childId || '').trim();

    if (!parentId || !childId) {
      throw new HttpsError(
          'failed-precondition',
          'Child access code is not linked to a child profile.',
      );
    }

    const childRef = db
        .collection('parents')
        .doc(parentId)
        .collection('children')
        .doc(childId);
    const childSnap = await transaction.get(childRef);

    if (!childSnap.exists) {
      throw new HttpsError('not-found', 'Child profile not found.');
    }

    const childData = childSnap.data() || {};
    if (childData.parentId !== parentId || childData.accessCode !== accessCode) {
      throw new HttpsError(
          'failed-precondition',
          'Child access code does not match the child profile.',
      );
    }

    const linkedAuthUid = childData.linkedAuthUid;
    if (linkedAuthUid != null) {
      if (typeof linkedAuthUid !== 'string' || !linkedAuthUid.trim()) {
        throw new HttpsError(
            'failed-precondition',
            'Child profile has an invalid device-link state.',
        );
      }

      if (linkedAuthUid !== request.auth.uid) {
        throw new HttpsError(
            'failed-precondition',
            'This child profile is already linked to another device.',
        );
      }
    }

    transaction.update(childRef, {
      linkedDevice: true,
      linkedAuthUid: request.auth.uid,
    });

    return {
      parentId,
      childId,
      childName: String(childData.name || codeData.childName || ''),
      avatar: String(childData.avatar || codeData.avatar || 'owl'),
      friendCode: String(childData.friendCode || codeData.friendCode || ''),
    };
  });
});

const {createFriendRequest} = require('./friend-discovery');
exports.createFriendRequest = onCall((request) => createFriendRequest(db, request));

const {decideFriendRequest} = require('./friend-decisions');
exports.approveFriendRequest = onCall((request) => decideFriendRequest(db, request, 'approved'));
exports.blockFriendRequest = onCall((request) => decideFriendRequest(db, request, 'blocked'));

const {getParentFriendships, getParentFriendshipJourney} = require('./relationship-access');
exports.getParentFriendships = onCall((request) => getParentFriendships(db, request));
exports.getParentFriendshipJourney = onCall((request) => getParentFriendshipJourney(db, request));
