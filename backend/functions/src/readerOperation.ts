// The one way to declare an operation for a reader, as adminCall.ts is for an admin. The gate counts the call against
// its class's rate limit, checks the sign-in, logs the outcome and turns an unexpected error into the usual refusal
// (SC-03, SC-16, SC-18), so that an operation cannot leave a step out. Whether the account may act is not part of it,
// because the operations differ: accountStanding.ts and admin.ts answer that.
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/v2/https';
import type { Backend } from './admin.js';
import { callable } from './callable.js';
import { cannotVerify, unauthenticated } from './errors.js';
import { enforceRate } from './rateLimits.js';
import { logEveryOutcome, logSecurityRefusals } from './safeLog.js';

export const firebaseBackend = (): Backend => ({ db: getFirestore(), auth: getAuth() });

export interface ReaderOperation<T, B extends Backend> {
  name: string;
  backend: () => B;
  handler: (context: B & { uid: string; data: unknown }) => Promise<T>;
  // A check that answers a signed-out caller too. It runs after the rate limit and before the sign-in check.
  beforeSignIn?: (backend: B, data: unknown) => Promise<void>;
  // The outcome to log for a result. With it, every call is logged. Without it, only a security event is.
  outcome?: (result: T) => string;
}

// `call` is the deployed function. `answer` is the same gate and handler with the backend passed in, so that a test
// can make a step fail.
export function readerOperation<T, B extends Backend>({ name, backend, handler, beforeSignIn, outcome }: ReaderOperation<T, B>) {
  const answer = async (using: B, uid: string | undefined, data: unknown): Promise<T> => {
    const run = async () => {
      if (uid) await enforceRate(using.db, uid, name);
      await beforeSignIn?.(using, data);
      if (!uid) throw unauthenticated();
      return handler({ ...using, uid, data });
    };
    try {
      return await (outcome ? logEveryOutcome(name, uid, run, outcome) : logSecurityRefusals(name, uid, run));
    } catch (error) {
      // An error from a dependency may carry a link or a path, so its text goes nowhere.
      throw error instanceof HttpsError ? error : cannotVerify();
    }
  };
  return { answer, call: callable(name, (request) => answer(backend(), request.auth?.uid, request.data)) };
}
