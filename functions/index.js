const {onCall, HttpsError} = require('firebase-functions/v2/https');
const {onDocumentCreated, onDocumentWritten} =
  require('firebase-functions/v2/firestore');
const {setGlobalOptions} = require('firebase-functions/v2');
const admin = require('firebase-admin');
const {FieldValue} = require('firebase-admin/firestore');

admin.initializeApp();

// Keep defaults simple and explicit.
setGlobalOptions({
  region: 'europe-west2',
  memory: '256MiB',
  timeoutSeconds: 30,
});

const db = admin.firestore();

// Admin SDK bypasses Firestore rules, so every callable must enforce the
// same fail-closed, console-managed founder-only test account restriction.
async function requireFounderTestAccess(request) {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'You must be signed in.');
  }
  const approval = await db.doc('founder_test_access/approved').get();
  const uids = approval.exists ? approval.data().uids : null;
  if (!Array.isArray(uids) || !uids.includes(request.auth.uid)) {
    throw new HttpsError('permission-denied',
        'This account is not approved for the Natter test release.',
        {reason: 'founder-test-access-required'});
  }
}
const {safeSelection, syncFriendAvatarProjection, AvatarProjectionDenied} =
  require('./avatar-projection');

// Existing approved conversations are hydrated on demand. The callable
// returns no private profile data and cannot publish for an unrelated caller.
exports.refreshFriendAvatarProjection = onCall(async (request) => {
  await requireFounderTestAccess(request);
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
  await requireFounderTestAccess(request);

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

async function getVerifiedLinkedChild(parentId, childId, authUid) {
  if (!parentId || !childId) {
    throw new HttpsError(
        'invalid-argument',
        'requesterParentId and requesterChildId are required.',
    );
  }

  const childRef = db
      .collection('parents')
      .doc(parentId)
      .collection('children')
      .doc(childId);

  const childSnap = await childRef.get();

  if (!childSnap.exists) {
    throw new HttpsError(
        'not-found',
        'Requester child profile not found.',
    );
  }

  const data = childSnap.data() || {};

  if (data.linkedAuthUid !== authUid) {
    throw new HttpsError(
        'permission-denied',
        'Signed-in user is not linked to this child.',
    );
  }

  return {
    parentId,
    childId,
    name: data.name || '',
    friendCode: data.friendCode || '',
    ref: childRef,
    data,
  };
}

async function getChildByFriendCode(friendCode) {
  const codeRef = db.collection('child_friend_codes').doc(friendCode);
  const codeSnap = await codeRef.get();

  if (!codeSnap.exists) {
    throw new HttpsError('not-found', 'Friend code not found.');
  }

  const codeData = codeSnap.data() || {};
  const parentId = codeData.parentId;
  const childId = codeData.childId;

  if (!parentId || !childId) {
    throw new HttpsError(
        'failed-precondition',
        'Friend code record is missing parentId or childId.',
    );
  }

  const childSnap = await db
      .collection('parents')
      .doc(parentId)
      .collection('children')
      .doc(childId)
      .get();

  if (!childSnap.exists) {
    throw new HttpsError('not-found', 'Target child profile not found.');
  }

  const childData = childSnap.data() || {};

  return {
    parentId,
    childId,
    name: childData.name || '',
    friendCode: childData.friendCode || friendCode,
    ref: childSnap.ref,
    data: childData,
  };
}

exports.createFriendRequest = onCall(async (request) => {
  try {
    console.log('STEP 1: callable entered');

    await requireFounderTestAccess(request);

    console.log('STEP 2: auth present', request.auth.uid);

    const targetFriendCode = String(
        (request.data && request.data.targetFriendCode) || '',
    ).trim();

    const requesterParentId = String(
        (request.data && request.data.requesterParentId) || '',
    ).trim();

    const requesterChildId = String(
        (request.data && request.data.requesterChildId) || '',
    ).trim();

    console.log('STEP 3: targetFriendCode', targetFriendCode);

    if (!targetFriendCode) {
      throw new HttpsError(
          'invalid-argument',
          'targetFriendCode is required.',
      );
    }

    console.log('STEP 4: before requester lookup');
    const requester = await getVerifiedLinkedChild(
        requesterParentId,
        requesterChildId,
        request.auth.uid,
    );
    console.log('STEP 5: requester resolved', requester.childId);

    console.log('STEP 6: before recipient lookup');
    const recipient = await getChildByFriendCode(targetFriendCode);
    console.log('STEP 7: recipient resolved', recipient.childId);

    if (requester.childId === recipient.childId) {
      throw new HttpsError(
          'invalid-argument',
          'A child cannot add themselves as a friend.',
      );
    }

    console.log('STEP 8: before request write');
    const pair = [requester.childId, recipient.childId].sort();
    const requestId = `${pair[0]}_${pair[1]}`;
    const requestRef = db.collection('friend_requests').doc(requestId);

    await requestRef.set({
      status: 'pending',

      requesterParentId: requester.parentId,
      requesterChildId: requester.childId,
      requesterChildName: requester.name,
      requesterFriendCode: requester.friendCode,

      recipientParentId: recipient.parentId,
      recipientChildId: recipient.childId,
      recipientChildName: recipient.name,
      recipientFriendCode: recipient.friendCode,

      participantChildIds: [requester.childId, recipient.childId],
      participantParentIds: [requester.parentId, recipient.parentId],

      createdAt: FieldValue.serverTimestamp(),
      respondedAt: null,
      respondedByParentId: null,
    }, {merge: false});

    console.log('STEP 9: request write complete');

    return {
      ok: true,
      requestId: requestRef.id,
      recipientChildName: recipient.name,
    };
  } catch (error) {
    console.error('createFriendRequest failed', error);
    throw error;
  }
});

exports.approveFriendRequest = onCall(async (request) => {
  await requireFounderTestAccess(request);

  const requestId = String(
      (request.data && request.data.requestId) || '',
  ).trim();

  if (!requestId) {
    throw new HttpsError(
        'invalid-argument',
        'requestId is required.',
    );
  }

  const requestRef = db.collection('friend_requests').doc(requestId);

  return db.runTransaction(async (transaction) => {
    const requestSnap = await transaction.get(requestRef);

    if (!requestSnap.exists) {
      throw new HttpsError(
          'not-found',
          'Friend request not found.',
      );
    }

    const data = requestSnap.data() || {};

    if (data.status !== 'pending') {
      throw new HttpsError(
          'failed-precondition',
          'Request is not pending.',
      );
    }

    const requiredIdentityFields = [
      'requesterChildId',
      'requesterParentId',
      'recipientChildId',
      'recipientParentId',
    ];
    const hasValidIdentity = requiredIdentityFields.every((field) =>
      typeof data[field] === 'string' &&
        data[field].trim().length > 0 &&
        data[field] === data[field].trim(),
    );

    if (!hasValidIdentity) {
      throw new HttpsError(
          'failed-precondition',
          'Friend request has invalid participant identity.',
      );
    }

    if (data.recipientParentId !== request.auth.uid) {
      throw new HttpsError(
          'permission-denied',
          'Only the recipient parent can approve this request.',
      );
    }

    const {
      requesterChildId,
      requesterParentId,
      requesterChildName,
      requesterFriendCode,
      recipientChildId,
      recipientParentId,
      recipientChildName,
      recipientFriendCode,
    } = data;

    const pair = [requesterChildId, recipientChildId].sort();
    const friendshipId = `${pair[0]}_${pair[1]}`;
    const conversationId = friendshipId;

    const friendshipRef = db.collection('friendships').doc(friendshipId);
    const conversationRef = db.collection('conversations').doc(conversationId);
    const requesterConversationRef = db
        .collection('parents')
        .doc(requesterParentId)
        .collection('children')
        .doc(requesterChildId)
        .collection('conversation_refs')
        .doc(conversationId);
    const recipientConversationRef = db
        .collection('parents')
        .doc(recipientParentId)
        .collection('children')
        .doc(recipientChildId)
        .collection('conversation_refs')
        .doc(conversationId);

    transaction.set(friendshipRef, {
      childIds: [requesterChildId, recipientChildId],
      parentIds: [requesterParentId, recipientParentId],

      children: {
        [requesterChildId]: {
          parentId: requesterParentId,
          name: requesterChildName,
          friendCode: requesterFriendCode,
        },
        [recipientChildId]: {
          parentId: recipientParentId,
          name: recipientChildName,
          friendCode: recipientFriendCode,
        },
      },

      status: 'active',
      friendshipHealth: 0,
      friendshipStage: 'seedling',
      lastFriendshipStage: 'seedling',

      blockedByChildIds: [],
      blockedAtByChildId: {},

      createdAt: FieldValue.serverTimestamp(),
    }, {merge: false});

    const seedlingMomentRef = friendshipRef
        .collection('friendship_moments')
        .doc();

    transaction.set(seedlingMomentRef, {
      type: 'friendship_started',
      fromStage: '',
      toStage: 'seedling',
      title: 'Seedling Friendship',
      description: 'This friendship has begun.',
      createdAt: FieldValue.serverTimestamp(),
    });

    transaction.set(conversationRef, {
      friendshipId: friendshipId,
      participantChildIds: [requesterChildId, recipientChildId],
      participantParentIds: [requesterParentId, recipientParentId],
      participantNames: [requesterChildName, recipientChildName],

      status: 'active',
      blockedByChildIds: [],

      createdAt: FieldValue.serverTimestamp(),
      lastMessage: '',
      lastMessageSenderChildId: null,
      lastMessageAt: null,
    }, {merge: false});

    const conversationReferenceData = {
      conversationId,
      friendshipId,
      createdAt: FieldValue.serverTimestamp(),
    };

    transaction.set(requesterConversationRef, conversationReferenceData, {
      merge: false,
    });
    transaction.set(recipientConversationRef, conversationReferenceData, {
      merge: false,
    });

    transaction.set(requestRef, {
      status: 'approved',
      respondedAt: FieldValue.serverTimestamp(),
      respondedByParentId: request.auth.uid,
    }, {merge: true});

    return {
      ok: true,
      friendshipId,
      conversationId,
    };
  });
});

exports.blockFriendRequest = onCall(async (request) => {
  await requireFounderTestAccess(request);

  const requestId = String(request.data && request.data.requestId || '').trim();

  if (!requestId) {
    throw new HttpsError('invalid-argument', 'requestId is required.');
  }

  const parentId = request.auth.uid;
  const friendRequestRef = db.collection('friend_requests').doc(requestId);
  const friendRequestSnap = await friendRequestRef.get();

  if (!friendRequestSnap.exists) {
    throw new HttpsError('not-found', 'Friend request not found.');
  }

  const fr = friendRequestSnap.data() || {};

  if (fr.recipientParentId !== parentId) {
    throw new HttpsError(
        'permission-denied',
        'Only the recipient parent can block this request.',
    );
  }

  if (fr.status !== 'pending') {
    throw new HttpsError(
        'failed-precondition',
        'This request is no longer pending.',
    );
  }

  await friendRequestRef.set(
      {
        status: 'blocked',
        respondedAt: FieldValue.serverTimestamp(),
        respondedByParentId: parentId,
      },
      {merge: true},
  );

  return {ok: true};
});
