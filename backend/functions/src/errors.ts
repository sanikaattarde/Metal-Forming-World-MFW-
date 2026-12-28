// Shared refusals, from the category-plus-reason scheme in
// API_AND_BACKEND_CONTRACT.md section 2.5, mapped as section 11 proposes. The reason code travels in
// the error details. A refusal never repeats a value from the caller (SC-16).
//
// Section 11 lists no callable code for CONFLICT, so `aborted` is PROPOSED.
import { HttpsError } from 'firebase-functions/v2/https';
import { ADMIN_REASONS } from './adminContract.js';
import type { AdminReason } from './adminContract.js';

// A refusal the admin panel can get. Only a reason of the contract compiles, and the code is the contract's.
export const refuse = (reason: AdminReason, message: string, details: Record<string, unknown> = {}) =>
  new HttpsError(ADMIN_REASONS[reason], message, { reason, ...details });

export const unauthenticated = () => new HttpsError('unauthenticated', 'Sign-in is required.');

export const forbidden = () => new HttpsError('permission-denied', 'You do not have access to this.');

// A browser call from an address that is not the admin panel's (callable.ts, SC-22).
export const originNotAllowed = () => refuse('ORIGIN_NOT_ALLOWED', 'This address may not call the service.');

export const invalidArgument = (fields: string[]) =>
  new HttpsError('invalid-argument', 'One or more values are missing or not valid.', { fields });

export const notFound = () => new HttpsError('not-found', 'That record does not exist.');

export const gone = () => refuse('GONE', 'That record was permanently deleted.');

export const staleRecord = () => refuse('STALE_RECORD', 'The record has changed since it was opened.');

export const nameTaken = () => refuse('NAME_TAKEN', 'Another record already has that name.');

export const inUse = () => refuse('IN_USE', 'That record is in use.');

export const noAcceptedFile = () => refuse('NO_ACCEPTED_FILE', 'That issue has no accepted file.');

// OP-21: an issue is published only with a cover (OQ-22 working position of 14 November 2026, PROVISIONAL).
export const noCover = () => refuse('NO_COVER', 'That issue has no cover.');

export const accountClosed = () => refuse('ACCOUNT_CLOSED', 'This account is closed.');

export const emailNotVerified = () => refuse('EMAIL_NOT_VERIFIED', 'Verify your email address to continue.');

export const profileIncomplete = () =>
  new HttpsError('failed-precondition', 'Complete your profile to continue.', { reason: 'PROFILE_INCOMPLETE' });

export const issueNotAvailable = () =>
  new HttpsError('failed-precondition', 'That issue is not available.', { reason: 'ISSUE_NOT_AVAILABLE' });

export const noCurrentFile = () =>
  new HttpsError('failed-precondition', 'That issue has no file to open.', { reason: 'NO_CURRENT_FILE' });

export const alreadyDeleting = () =>
  new HttpsError('failed-precondition', 'This account is already being deleted.', { reason: 'ALREADY_DELETING' });

export const lastAdmin = () => refuse('LAST_ADMIN', 'At least one active admin must remain.');

export const notAnAdmin = () => refuse('NOT_AN_ADMIN', 'That account is not an active admin.');

// OP-24: the WordPress site could not be reached or read (API_AND_BACKEND_CONTRACT.md section 5.1).
export const siteUnavailable = () => refuse('SITE_UNAVAILABLE', 'The news site could not be reached.');

// The caller's authorisation could not be verified, or a needed record is unusable. Fail closed (SC-03).
export const cannotVerify = () =>
  new HttpsError('internal', 'The request could not be completed. Nothing was changed.');

// OP-25 and OP-26 (API_AND_BACKEND_CONTRACT.md section 5.1). The reason names are the contract's. CONFLICT for
// a retry that another attempt has started takes `aborted`, as the other conflicts do (PROPOSED).
export const targetNotAvailable = () => refuse('TARGET_NOT_AVAILABLE', 'The linked issue or post is not available.');

export const notRetryable = () => refuse('NOT_RETRYABLE', 'That send cannot be retried.');

export const attemptInProgress = () => refuse('ATTEMPT_IN_PROGRESS', 'Another attempt at that send has started.');

// The push service refused or could not be reached. The send record is marked failed, and its identifier
// travels in the details so that the panel can offer the retry.
export const pushFailed = (sendId: string) =>
  refuse('PUSH_FAILED', 'The notification could not be sent. It can be retried from the send log.', { send_id: sendId });
