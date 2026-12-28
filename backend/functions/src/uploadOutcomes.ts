// Every way OP-40 onUploadFinalized can end (API_AND_BACKEND_CONTRACT.md section 6), in one list. A new outcome is
// added here and nowhere else: `onJob` says whether it is a reason written to the upload job, and `securityEvent`
// whether its log line is `upload_rejected` (MOD02-P2-T03).
const OUTCOMES = {
  IGNORED: { onJob: false, securityEvent: false }, // not in the holding area
  ACCEPTED: { onJob: false, securityEvent: false },
  NO_PENDING_JOB: { onJob: false, securityEvent: true }, // removed, and there is no job to write to
  NOT_A_PDF: { onJob: true, securityEvent: true },
  // A PDF that needs a password to open (OQ-30 working position of 14 November 2026, PROVISIONAL): readers could
  // not open it. A PDF that only limits printing or copying opens without a password, so it is accepted.
  PDF_PROTECTED: { onJob: true, securityEvent: true },
  OVER_LIMIT: { onJob: true, securityEvent: true },
  UPLOADER_NOT_AUTHORISED: { onJob: true, securityEvent: true },
  ISSUE_NOT_FOUND: { onJob: true, securityEvent: true }, // added by spike note 09
  COVER_INVALID: { onJob: true, securityEvent: true },
} as const satisfies Record<string, { onJob: boolean; securityEvent: boolean }>;

export type UploadOutcome = keyof typeof OUTCOMES;

// The outcomes a refused job can carry as its reason. NO_PENDING_JOB is not one.
export type Rejection = { [Name in UploadOutcome]: (typeof OUTCOMES)[Name]['onJob'] extends true ? Name : never }[UploadOutcome];

export const isUploadSecurityEvent = (outcome: string): boolean =>
  Object.hasOwn(OUTCOMES, outcome) && OUTCOMES[outcome as UploadOutcome].securityEvent;
