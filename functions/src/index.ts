import * as admin from 'firebase-admin';
import * as logger from 'firebase-functions/logger';
import {onCall, HttpsError} from 'firebase-functions/v2/https';

admin.initializeApp();

const db = admin.firestore();

type DecisionPayload = {
  caseId: string;
  outcome: 'approved' | 'changesRequested' | 'rejected';
  notes: string;
};

const statusByOutcome: Record<DecisionPayload['outcome'], string> = {
  approved: 'approved',
  changesRequested: 'changes_requested',
  rejected: 'rejected',
};

export const transitionCaseStatus = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Authentication is required.');
  }

  const caseId = String(request.data.caseId ?? '');
  const nextStatus = String(request.data.nextStatus ?? '');
  if (!caseId || !nextStatus) {
    throw new HttpsError('invalid-argument', 'caseId and nextStatus are required.');
  }

  const leaseCaseRef = db.collection('leaseHolderCases').doc(caseId);
  const leaseCaseSnap = await leaseCaseRef.get();
  if (!leaseCaseSnap.exists) {
    throw new HttpsError('not-found', 'Case was not found.');
  }

  const leaseCase = leaseCaseSnap.data()!;
  if (leaseCase.landlordId !== request.auth.uid && leaseCase.tenantId !== request.auth.uid) {
    throw new HttpsError('permission-denied', 'You are not assigned to this case.');
  }

  await leaseCaseRef.update({
    status: nextStatus,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  await db.collection('auditEvents').add({
    actorId: request.auth.uid,
    subjectUserId: leaseCase.tenantId,
    propertyId: leaseCase.propertyId,
    caseId,
    action: 'status_transition',
    details: {status: nextStatus},
    occurredAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  logger.info('Case transitioned', {caseId, nextStatus, actorId: request.auth.uid});
  return {ok: true};
});

export const submitReviewDecision = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Authentication is required.');
  }

  const payload = request.data as DecisionPayload;
  if (!payload.caseId || !payload.outcome || !payload.notes) {
    throw new HttpsError('invalid-argument', 'caseId, outcome, and notes are required.');
  }

  const leaseCaseRef = db.collection('leaseHolderCases').doc(payload.caseId);
  const leaseCaseSnap = await leaseCaseRef.get();
  if (!leaseCaseSnap.exists) {
    throw new HttpsError('not-found', 'Case was not found.');
  }

  const leaseCase = leaseCaseSnap.data()!;
  if (leaseCase.landlordId !== request.auth.uid) {
    throw new HttpsError('permission-denied', 'Only the assigned landlord can decide this case.');
  }

  const batch = db.batch();
  batch.set(db.collection('reviewDecisions').doc(), {
    caseId: payload.caseId,
    propertyId: leaseCase.propertyId,
    tenantId: leaseCase.tenantId,
    reviewerId: request.auth.uid,
    outcome: payload.outcome,
    notes: payload.notes,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  batch.update(leaseCaseRef, {
    status: statusByOutcome[payload.outcome],
    notes: payload.notes,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  batch.set(db.collection('auditEvents').doc(), {
    actorId: request.auth.uid,
    subjectUserId: leaseCase.tenantId,
    propertyId: leaseCase.propertyId,
    caseId: payload.caseId,
    action: 'review_decision',
    details: {outcome: payload.outcome},
    occurredAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  await batch.commit();

  logger.info('Review decision submitted', {
    caseId: payload.caseId,
    outcome: payload.outcome,
    actorId: request.auth.uid,
  });
  return {ok: true};
});
