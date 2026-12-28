// What the admin panel relies on: the operations it may call, the reasons each can refuse with, and the limits both
// sides hold. The panel is built and deployed apart from the functions and shares no code with them, so a test compares
// its copies in `admin/` with this file, and this file with the operations' own code
// (`backend/test/u15-admin-contract.test.mjs`). No imports, so that anything can read it.
//
// The names and the scheme are API_AND_BACKEND_CONTRACT.md sections 2.5 and 5.

// Each reason and the callable code it travels with. errors.ts makes the refusals from this table.
export const ADMIN_REASONS = {
  ORIGIN_NOT_ALLOWED: 'permission-denied',
  ACCOUNT_CLOSED: 'failed-precondition',
  EMAIL_NOT_VERIFIED: 'failed-precondition',
  RATE_LIMITED: 'resource-exhausted',
  GONE: 'not-found',
  STALE_RECORD: 'aborted',
  NAME_TAKEN: 'aborted',
  IN_USE: 'failed-precondition',
  NO_ACCEPTED_FILE: 'failed-precondition',
  NO_COVER: 'failed-precondition',
  NOT_UNPUBLISHED: 'failed-precondition',
  CONFIRMATION_MISMATCH: 'failed-precondition',
  SITE_UNAVAILABLE: 'unavailable',
  TARGET_NOT_AVAILABLE: 'failed-precondition',
  NOT_RETRYABLE: 'failed-precondition',
  ATTEMPT_IN_PROGRESS: 'aborted',
  PUSH_FAILED: 'unavailable',
  EXPORT_TOO_LARGE: 'failed-precondition',
  FEATURE_OFF: 'failed-precondition',
  RECENT_SIGN_IN_REQUIRED: 'failed-precondition',
  ALREADY_ADMIN: 'failed-precondition',
  NOT_AN_ADMIN: 'failed-precondition',
  LAST_ADMIN: 'failed-precondition',
  TARGET_ACCOUNT_CLOSED: 'failed-precondition',
  TARGET_EMAIL_NOT_VERIFIED: 'failed-precondition',
  STALE_ADMIN_STATE: 'aborted',
} as const;

export type AdminReason = keyof typeof ADMIN_REASONS;

// The gate of every privileged operation answers first (adminCall.ts), so each has its reasons.
const gated = (...own: AdminReason[]): AdminReason[] => ['ORIGIN_NOT_ALLOWED', 'ACCOUNT_CLOSED', 'EMAIL_NOT_VERIFIED', 'RATE_LIMITED', ...own];

export const ADMIN_OPERATIONS = {
  // For any signed-in account. It reports an unverified address and does not refuse it.
  getMyAdminRole: ['ORIGIN_NOT_ALLOWED', 'ACCOUNT_CLOSED', 'RATE_LIMITED'],
  listIssuesForAdmin: gated(),
  saveIssue: gated('GONE', 'STALE_RECORD'),
  publishIssue: gated('NO_ACCEPTED_FILE', 'NO_COVER'),
  unpublishIssue: gated(),
  deleteIssue: gated('GONE', 'NOT_UNPUBLISHED', 'CONFIRMATION_MISMATCH'),
  saveCategory: gated('NAME_TAKEN'),
  deleteCategory: gated('IN_USE'),
  requestUpload: gated(),
  listUploadJobs: gated(),
  getUploadLimits: gated(),
  setNewsControl: gated(),
  listWordPressPosts: gated('SITE_UNAVAILABLE'),
  sendNotification: gated('TARGET_NOT_AVAILABLE', 'SITE_UNAVAILABLE', 'PUSH_FAILED'),
  retryNotification: gated('TARGET_NOT_AVAILABLE', 'SITE_UNAVAILABLE', 'PUSH_FAILED', 'NOT_RETRYABLE', 'ATTEMPT_IN_PROGRESS'),
  listNotificationSends: gated(),
  listRegisteredUsers: gated(),
  exportRegisteredUsers: gated('EXPORT_TOO_LARGE'),
  addAdmin: gated('FEATURE_OFF', 'RECENT_SIGN_IN_REQUIRED', 'STALE_ADMIN_STATE', 'ALREADY_ADMIN', 'TARGET_ACCOUNT_CLOSED', 'TARGET_EMAIL_NOT_VERIFIED'),
  removeAdmin: gated('FEATURE_OFF', 'RECENT_SIGN_IN_REQUIRED', 'STALE_ADMIN_STATE', 'NOT_AN_ADMIN', 'LAST_ADMIN'),
  listAdmins: gated('FEATURE_OFF'),
  listAdminChanges: gated('FEATURE_OFF'),
} satisfies Record<string, AdminReason[]>;

// PLACEHOLDERS. No document sets these. They are not decided values. The longest title and message of a notification,
// in characters.
export const PLACEHOLDER_NOTIFICATION_LIMITS = { title: 100, body: 400 } as const;
