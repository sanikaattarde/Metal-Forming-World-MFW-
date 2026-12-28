// Whether an account may act, answered in one place from its two halves: the identity provider's account and the
// record users/{uid} (DATABASE_AND_DATA_MODEL.md section 5.2). Both are read on the call itself, never from a token
// claim (INV-08, SC-04).
import type { Auth, UserRecord } from 'firebase-admin/auth';
import type { DocumentSnapshot } from 'firebase-admin/firestore';
import { accountClosed, emailNotVerified } from './errors.js';

// The provider's account, or null when it has none. Any other failure is passed on, so the caller fails closed (SC-03).
export async function readProviderUser(auth: Auth, uid: string): Promise<UserRecord | null> {
  try {
    return await auth.getUser(uid);
  } catch (error) {
    if ((error as { code?: string }).code === 'auth/user-not-found') return null;
    throw error;
  }
}

export interface AccountStanding {
  accountClosed: boolean;
  emailVerified: boolean;
}

// A registered reader may have no account record yet, because OP-10 creates it, so a missing record is not a closed
// account. A missing provider account is.
export function accountStanding(providerUser: UserRecord | null, record: DocumentSnapshot): AccountStanding {
  return {
    accountClosed: !providerUser || providerUser.disabled || (record.exists && record.get('status') !== 'active'),
    emailVerified: providerUser?.emailVerified === true,
  };
}

// For a reader operation that needs an open account with a verified email. A closed account is reported first.
export function requireVerifiedAccount(providerUser: UserRecord | null, record: DocumentSnapshot): void {
  const standing = accountStanding(providerUser, record);
  if (standing.accountClosed) throw accountClosed();
  if (!standing.emailVerified) throw emailNotVerified();
}
