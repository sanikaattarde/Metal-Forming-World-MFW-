// The cover part of SCR-W-04, in the issue editor (FR-ADMIN-008, MOD12-P2-T02; OQ-22 working position of
// 14 November 2026, PROVISIONAL): choose a JPEG or PNG, see it, upload it through OP-19, and follow OP-40's
// check through OP-20. The server checks the format, the size, the width and the shape, and stores a clean
// JPEG copy; the panel checks only the type and the size, to save a wasted upload. An issue is published
// only with a cover. A replacement keeps the current cover until the new one is accepted. PROVISIONAL look of 15 November 2026.
import { useEffect, useState } from 'react';
import type { CallFn } from './adminApi';
import { COVER_TYPES } from './data';
import type { UploadJob, UploadLimits } from './data';
import { COVER_REJECTIONS } from './describeError';
import type { FileSender } from './services';
import { Alert, megabytes, UploadJobs } from './ui';
import { useUploadFlow } from './uploadFlow';

interface Props {
  api: CallFn;
  upload: FileSender;
  issueId: string;
  coverUrl: string | null;
  limits: UploadLimits | null;
  onAccepted: () => void;
}

export const COVER_TEXT = {
  notImage: 'Choose a JPEG or PNG image.',
  empty: 'The image is empty.',
  tooLarge: 'The image is larger than the cover limit.',
  none: 'No cover yet. An issue needs a cover before it can be published.',
  replaceNote: 'The current cover stays until a new one is accepted.',
  accepted: 'Cover accepted. The server stored a copy without the photo details.',
  rules: (limits: UploadLimits) =>
    `A JPEG or PNG of up to ${megabytes(limits.cover.max_bytes)}, at least ${limits.cover.min_width_px} pixels wide, ` +
    `and portrait: its height between ${limits.cover.min_height_ratio} and ${limits.cover.max_height_ratio} times its width (A4 is 1.41).`,
} as const;

export const coverRejectionText = (job: Pick<UploadJob, 'reason' | 'detail'>) =>
  (job.reason === 'COVER_INVALID' ? job.detail && COVER_REJECTIONS[job.detail] : job.reason && COVER_REJECTIONS[job.reason]) ??
  'The image was refused and deleted.';

const jobLine = (job: UploadJob) => {
  if (job.status === 'accepted') return 'Accepted';
  if (job.status === 'rejected') return coverRejectionText(job);
  return 'Waiting for the image or the check';
};

// The type the browser reports, or one read from the name when it reports none.
const typeOf = (file: File): string => {
  if (file.type) return file.type;
  const name = file.name.toLowerCase();
  if (name.endsWith('.jpg') || name.endsWith('.jpeg')) return 'image/jpeg';
  if (name.endsWith('.png')) return 'image/png';
  return '';
};

// A preview of the chosen image, made in the browser. Nothing is sent to show it.
function usePreview(file: File | null): string | null {
  const [url, setUrl] = useState<string | null>(null);
  useEffect(() => {
    if (!file || typeof URL.createObjectURL !== 'function') return setUrl(null);
    const made = URL.createObjectURL(file);
    setUrl(made);
    return () => URL.revokeObjectURL(made);
  }, [file]);
  return url;
}

export function CoverSection({ api, upload, issueId, coverUrl, limits, onAccepted }: Props) {
  const allowed: readonly string[] = limits?.cover.content_types ?? COVER_TYPES;
  const { file, choose, start, jobs, busy, progress, message, status } = useUploadFlow({
    api,
    upload,
    issueId,
    kind: 'cover',
    refuse: (chosen) => {
      if (!allowed.includes(typeOf(chosen))) return COVER_TEXT.notImage;
      if (chosen.size === 0) return COVER_TEXT.empty;
      if (limits && chosen.size > limits.cover.max_bytes) return COVER_TEXT.tooLarge;
      return null;
    },
    contentType: typeOf,
    tooLarge: COVER_TEXT.tooLarge,
    accepted: () => COVER_TEXT.accepted,
    rejected: coverRejectionText,
    onAccepted,
  });
  const preview = usePreview(file);

  return (
    <section className="card" aria-labelledby="cover-heading">
      <h3 id="cover-heading">Cover</h3>
      {coverUrl ? <img src={coverUrl} alt="Current cover" className="cover" width={160} /> : <p>{COVER_TEXT.none}</p>}
      {limits && <p>{COVER_TEXT.rules(limits)}</p>}
      {coverUrl && <p>{COVER_TEXT.replaceNote}</p>}
      <label htmlFor="issue-cover">Cover image</label>
      <input id="issue-cover" type="file" accept="image/jpeg,image/png,.jpg,.jpeg,.png" disabled={busy} onChange={(e) => choose(e.target.files?.[0] ?? null)} />
      {file && <p>{`${file.name}, ${megabytes(file.size)}`}</p>}
      {preview && <img src={preview} alt="Chosen image" className="cover" width={160} />}
      <button type="button" disabled={!file || busy} onClick={() => void start()}>
        {coverUrl ? 'Replace cover' : 'Upload cover'}
      </button>
      {progress && <p aria-live="polite">{progress}</p>}
      {status && <p role="status">{status}</p>}
      <Alert text={message} />
      <UploadJobs caption="Cover uploads of this issue" jobs={jobs} result={jobLine} />
    </section>
  );
}
