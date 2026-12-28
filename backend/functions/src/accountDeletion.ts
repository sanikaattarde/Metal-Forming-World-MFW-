// PROVISIONAL (DEC-029, OQ-24). OP-12 requestAccountDeletion, from
// API_AND_BACKEND_CONTRACT.md section 4, on the working position of immediate deletion (GS-Q50, TD-19).
// OQ-24 (whether any record is kept) is OPEN, so nothing is kept. The backend stores no push token: the app ends
// the device's topic subscriptions when the session ends (MOD11-P2-T04, OQ-55). A deletion that stops
// part-way is finished by scheduledMaintenance (maintenance.ts, OP-41).
import type { Auth } from 'firebase-admin/auth';
import { FieldValue } from 'firebase-admin/firestore';
import type { Firestore } from 'firebase-admin/firestore';
import { applyAdminRemoval, planAdminRemoval } from './admin.js';
import { alreadyDeleting, invalidArgument } from './errors.js';
import { removeCounters } from './rateLimits.js';
import { firebaseBackend, readerOperation } from './readerOperation.js';
import { logSecurityEvent } from './safeLog.js';
import { isNonEmptyText, isObject, unknownFields } from './validation.js';

const OPERATION = 'requestAccountDeletion';
const FIELDS = new Set(['request_id', 'confirm']);

// The reader's own records under users/{uid} (DATABASE_AND_DATA_MODEL.md section 13.3).
export const OWN_COLLECTIONS = ['profile', 'consents', 'bookmarks', 'favourites', 'notification_preferences'];

// Passed in, so that a test can make a step fail.
export interface DeletionBackend {
  db: Firestore;
  auth: Auth;
}

export type DeletionState = 'deleted' | 'deleting';

const ignoreMissingAccount = (error: { code?: string }) => {
  if (error.code !== 'auth/user-not-found') throw error;
};

// Every step can run again, so the cleanup repeats all of them whatever stopped a deletion (OP-41). The
// user record goes last, after the sign-in account, so that a deletion that stopped part-way can still be
// found by its status.
export async function eraseAccount({ db, auth }: DeletionBackend, uid: string): Promise<void> {
  const userRef = db.collection('users').doc(uid);

  // 1. End the sessions. A token already issued stays valid until it expires (spike note 10).
  await auth.revokeRefreshTokens(uid).catch(ignoreMissingAccount);

  // 2. The reader's own records.
  for (const name of OWN_COLLECTIONS) await db.recursiveDelete(userRef.collection(name));

  // 3. The admin role record, removed with the account (section 13.3). The count was taken down when the
  // deletion was confirmed. The rate-limit counters go too: they hold the identifier.
  await db.collection('admin_roles').doc(uid).delete();
  await removeCounters(db, uid);

  // 4. The sign-in account.
  await auth.deleteUser(uid).catch(ignoreMissingAccount);

  // 5. The user record, and anything else left under it.
  await db.recursiveDelete(userRef);
}

// The operation behind its gate.
export async function requestDeletion(backend: DeletionBackend, uid: string, data: unknown): Promise<DeletionState> {
  // The account is always the caller's own: the operation takes no account identifier.
  const input = isObject(data) ? data : {};
  const invalid = unknownFields(input, FIELDS);
  if (!isNonEmptyText(input.request_id)) invalid.push('request_id');
  // FR-PRIV-004 asks for a confirmation. The field's name is PROPOSED.
  if (input.confirm !== true) invalid.push('confirm');
  if (invalid.length > 0) throw invalidArgument(invalid.sort());

  const { db } = backend;
  const userRef = db.collection('users').doc(uid);
  let removedAdmin = false;
  await db.runTransaction(async (tx) => {
    const user = await tx.get(userRef);
    if (user.exists && user.get('status') === 'deleting') throw alreadyDeleting();

    // An active admin leaves the count in the same transaction, and the last one cannot leave (INV-03).
    const plan = await planAdminRemoval(tx, db, uid);
    const now = FieldValue.serverTimestamp();
    // A reader who never saved a profile has no record yet. One is written, so the cleanup can find it.
    tx.set(userRef, { user_id: uid, status: 'deleting', deletion_requested_at: now, ...(user.exists ? {} : { created_at: now }) }, { merge: true });
    if (plan) applyAdminRemoval(tx, plan);
    removedAdmin = plan !== null; // the last attempt of the transaction is the one that counts
  });
  if (removedAdmin) logSecurityEvent('admin_removed', { operation: OPERATION, caller: uid, outcome: 'removed' });

  try {
    await eraseAccount(backend, uid);
    return 'deleted';
  } catch {
    // The deletion has started and the account is closed. The cleanup finishes it (OP-41).
    return 'deleting';
  }
}

export const { call: requestAccountDeletion } = readerOperation({
  name: OPERATION,
  backend: firebaseBackend,
  handler: async ({ uid, data, ...backend }) => ({ state: await requestDeletion(backend, uid, data) }),
  outcome: ({ state }) => state,
});
