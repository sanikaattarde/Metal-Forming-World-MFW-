// The upload steps shared by the issue-file and cover sections of the issue editor (MOD12-P2-T02,
// SCR-W-04): ask OP-19 for a job and an address, send the file, then follow the job through OP-20 while
// OP-40 checks it on the server. Each section gives its own checks and wording.
import { useState } from 'react';
import type { CallFn } from './adminApi';
import { newRequestId, requestUpload, uploadJobs } from './data';
import type { UploadJob, UploadKind } from './data';
import { usePageRequest } from './pageRequest';
import type { FileSender } from './services';
import { UploadError } from './upload';

// PLACEHOLDERS. How often, and how many times, a section asks OP-20 whether the check has finished.
export const PLACEHOLDER_POLL_MS = 2000;
export const PLACEHOLDER_POLL_TIMES = 90;

export const FLOW_TEXT = {
  sending: 'Uploading',
  checking: 'Uploaded. The server is checking the file…',
  stillChecking: 'The check is taking longer than usual. The list below shows the result when it finishes.',
  broken: 'The upload did not finish. Choose Upload again to continue with the same file.',
} as const;

interface Options {
  api: CallFn;
  upload: FileSender;
  issueId: string;
  kind: UploadKind;
  // A reason to refuse the file in the panel, before anything is asked, or null.
  refuse: (file: File) => string | null;
  contentType: (file: File) => string;
  tooLarge: string;
  accepted: (job: UploadJob) => string;
  rejected: (job: UploadJob) => string;
  onAccepted: () => void;
}

export function useUploadFlow({ api, upload, issueId, kind, refuse, contentType, tooLarge, accepted, rejected, onAccepted }: Options) {
  const [file, setFile] = useState<File | null>(null);
  // One request identifier per chosen file, so Upload again continues the same job (OP-19).
  const [requestId, setRequestId] = useState(newRequestId);
  const [progress, setProgress] = useState<string | null>(null);
  const { data: jobs, reload, busy, message, status, act, say } = usePageRequest(
    // The issue's jobs of both kinds come back together; each section lists its own.
    async () => (await uploadJobs(api, { issue_id: issueId })).filter((job) => (job.kind ?? 'pdf') === kind),
    [api, issueId, kind],
  );

  function choose(chosen: File | null) {
    setFile(chosen);
    setRequestId(newRequestId());
    say({ message: null, status: null });
    setProgress(null);
  }

  async function follow(jobId: string): Promise<UploadJob | null> {
    for (let i = 0; i < PLACEHOLDER_POLL_TIMES; i += 1) {
      const [job] = await uploadJobs(api, { job_id: jobId });
      if (job && job.status !== 'pending') return job;
      await upload.wait(PLACEHOLDER_POLL_MS);
    }
    return null;
  }

  // Sends the file and follows its job to the end, or gives null when the check takes too long.
  async function send(chosen: File): Promise<UploadJob | null> {
    const job = await requestUpload(api, requestId, issueId, chosen.size, kind, contentType(chosen));
    if (job.upload_url && job.upload_headers) {
      setProgress(`${FLOW_TEXT.sending} 0%`);
      await upload.send({ upload_url: job.upload_url, upload_headers: job.upload_headers }, chosen, (sent) =>
        setProgress(`${FLOW_TEXT.sending} ${Math.floor((sent / chosen.size) * 100)}%`),
      );
    }
    setProgress(FLOW_TEXT.checking);
    const finished = await follow(job.job_id);
    setProgress(null);
    await reload();
    return finished;
  }

  async function start() {
    if (!file) return;
    const refusal = refuse(file);
    if (refusal) return say({ message: refusal });
    await act(() => send(file), {
      done: (job) => {
        if (!job) return FLOW_TEXT.stillChecking;
        setFile(null);
        setRequestId(newRequestId());
        if (job.status !== 'accepted') return say({ message: rejected(job) });
        onAccepted();
        return accepted(job);
      },
      failed: ({ fields }, error) => {
        setProgress(null);
        if (error instanceof UploadError) return FLOW_TEXT.broken;
        return fields?.includes('declared_size_bytes') ? tooLarge : null;
      },
    });
  }

  return { file, choose, start, jobs: jobs ?? [], busy, progress, message, status };
}
