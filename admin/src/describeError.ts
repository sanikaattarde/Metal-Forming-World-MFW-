// Turns a server refusal into a message for the admin. PLACEHOLDER wording: there is no M2 design.
// The server's own message is never shown, and neither is any value the admin typed.

const FIELD_LABELS: Record<string, string> = {
  title: 'Title',
  description: 'Description',
  category_id: 'Category',
  segment_ids: 'Segments',
  publication_date: 'Publication date',
  year: 'Year',
  edition: 'Edition',
  name: 'Name',
  display_order: 'Order',
  body: 'Message',
  target_type: 'Opens',
  target_ref: 'Linked issue or post',
};

export const ERRORS = {
  stale: 'This record changed after you opened it. Reload it to see the latest version, then make your change again.',
  nameTaken: 'Another category already has that name.',
  inUse: 'This category is used by at least one issue, so it cannot be deleted.',
  noAcceptedFile: 'This issue has no accepted PDF yet, so it cannot be published.',
  noCover: 'This issue has no cover yet, so it cannot be published. Upload a cover first.',
  gone: 'This issue was deleted.',
  siteUnavailable: 'The news site could not be reached. Try again later.',
  notFound: 'This record no longer exists. Reload the list.',
  targetNotAvailable: 'The linked issue is not published, or the linked post is missing or hidden in the app.',
  notRetryable: 'This notification was already accepted, so it cannot be sent again.',
  attemptInProgress: 'An attempt at this notification is still running. Wait a few minutes, then reload the log.',
  pushFailed: 'The notification could not be sent. It is in the send log as failed, where it can be retried.',
  exportTooLarge: 'The reader list is too long to export in one file.',
  rateLimited: 'Too many requests in a short time. Wait a minute, then try again.',
  notUnpublished: 'Unpublish the issue before deleting it.',
  confirmationMismatch: 'The title typed does not match the issue title.',
  featureOff: 'Adding and removing admins is not switched on for this project.',
  recentSignIn: 'For this change, sign out and sign in again, then repeat it.',
  alreadyAdmin: 'That account is already an admin.',
  notAnAdmin: 'That account is not an active admin.',
  lastAdmin: 'At least one active admin must remain.',
  targetClosed: 'That account is closed.',
  targetUnverified: 'That reader has not verified their email address yet.',
  staleAdmins: 'The admin list changed. Reload it, then try again.',
  noAccount: 'No account uses that address.',
  fields: 'Check these fields: ',
  other: 'The change could not be saved. Try again.',
} as const;

// The panel's words for each reason the server can give (backend/functions/src/adminContract.ts). The backend's U15
// test compares the two, both ways. The reasons that end the session have no words here (adminApi.ts).
export const REASON_TEXTS: Record<string, string> = {
  STALE_RECORD: ERRORS.stale,
  NAME_TAKEN: ERRORS.nameTaken,
  IN_USE: ERRORS.inUse,
  NO_ACCEPTED_FILE: ERRORS.noAcceptedFile,
  NO_COVER: ERRORS.noCover,
  GONE: ERRORS.gone,
  SITE_UNAVAILABLE: ERRORS.siteUnavailable,
  TARGET_NOT_AVAILABLE: ERRORS.targetNotAvailable,
  NOT_RETRYABLE: ERRORS.notRetryable,
  ATTEMPT_IN_PROGRESS: ERRORS.attemptInProgress,
  PUSH_FAILED: ERRORS.pushFailed,
  EXPORT_TOO_LARGE: ERRORS.exportTooLarge,
  NOT_UNPUBLISHED: ERRORS.notUnpublished,
  CONFIRMATION_MISMATCH: ERRORS.confirmationMismatch,
  FEATURE_OFF: ERRORS.featureOff,
  RECENT_SIGN_IN_REQUIRED: ERRORS.recentSignIn,
  ALREADY_ADMIN: ERRORS.alreadyAdmin,
  NOT_AN_ADMIN: ERRORS.notAnAdmin,
  LAST_ADMIN: ERRORS.lastAdmin,
  TARGET_ACCOUNT_CLOSED: ERRORS.targetClosed,
  TARGET_EMAIL_NOT_VERIFIED: ERRORS.targetUnverified,
  STALE_ADMIN_STATE: ERRORS.staleAdmins,
  RATE_LIMITED: ERRORS.rateLimited,
};

// For a refusal with no reason, or one this build does not know.
const CODE_TEXTS: Record<string, string> = {
  'functions/resource-exhausted': ERRORS.rateLimited,
  'functions/not-found': ERRORS.notFound,
};

// What a server refusal says about itself: the callable's code, the reason, and the fields it names.
export interface Refusal {
  code?: string;
  reason?: string;
  fields?: string[];
}

export function refusalOf(error: unknown): Refusal {
  const { code, details } = (error ?? {}) as { code?: unknown; details?: { reason?: unknown; fields?: unknown } };
  return {
    code: typeof code === 'string' ? code : undefined,
    reason: typeof details?.reason === 'string' ? details.reason : undefined,
    fields: Array.isArray(details?.fields) ? details.fields.map(String) : undefined,
  };
}

export function describeError(error: unknown): string {
  const { code = '', reason = '', fields } = refusalOf(error);
  if (code === 'functions/invalid-argument' && fields) {
    const labels = fields.map((field) => FIELD_LABELS[field] ?? 'another field');
    return ERRORS.fields + [...new Set(labels)].join(', ') + '.';
  }
  return REASON_TEXTS[reason] ?? CODE_TEXTS[code] ?? ERRORS.other;
}

// Why the server deleted an uploaded file (OP-40). It says so on the upload job, not in a refusal.
export const REJECTIONS: Record<string, string> = {
  NOT_A_PDF: 'The file is not a usable PDF, so it was deleted.',
  PDF_PROTECTED: 'The PDF needs a password to open, so it was deleted. Save it without a password and upload it again.',
  OVER_LIMIT: 'The file is larger than the upload limit, so it was deleted.',
  UPLOADER_NOT_AUTHORISED: 'Your admin access had ended when the file arrived, so it was deleted.',
  ISSUE_NOT_FOUND: 'The issue no longer exists, so the file was deleted.',
};

// A cover's reason COVER_INVALID comes with a detail; the first four are those.
export const COVER_REJECTIONS: Record<string, string> = {
  FORMAT: 'The image is not a JPEG or PNG file, so it was deleted.',
  UNREADABLE: 'The image could not be read. It may be damaged, or too large in pixels. It was deleted.',
  TOO_NARROW: 'The image is narrower than the minimum width, so it was deleted.',
  SHAPE: 'The image is not a portrait close to A4 in shape, so it was deleted.',
  OVER_LIMIT: 'The image is larger than the cover limit, so it was deleted.',
  UPLOADER_NOT_AUTHORISED: 'Your admin access had ended when the image arrived, so it was deleted.',
  ISSUE_NOT_FOUND: 'The issue no longer exists, so the image was deleted.',
};
