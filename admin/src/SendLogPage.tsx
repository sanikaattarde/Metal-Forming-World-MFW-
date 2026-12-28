// SCR-W-08 Send log (FR-ADMIN-018, FR-STATE-007, MOD12-P2-T05): every notification sent, newest first, through
// OP-27, and a retry of one that failed or never reported back, through OP-26. Nothing retries on its own
// (INV-17). The columns wait for OQ-19 (PROVISIONAL). PROVISIONAL look of 15 November 2026; placeholder wording.
import { useState } from 'react';
import { Link } from 'react-router';
import type { CallFn } from './adminApi';
import { listSends, retryNotification } from './data';
import type { Reads, SendOutcome, SendRecord } from './data';
import { usePagedList, usePageRequest } from './pageRequest';
import { Alert, PageHead, showTime } from './ui';

interface Props {
  api: CallFn;
  read: Reads;
}

export const OUTCOME_LABELS: Record<SendOutcome, string> = {
  accepted: 'Accepted',
  failed: 'Failed',
  unknown: 'Unknown',
  pending: 'Sending',
};

export const LOG_TEXT = {
  empty: 'No notifications have been sent.',
  retried: 'Sent again. The push service accepted the notification.',
} as const;

const opens = (send: SendRecord): string => {
  if (send.target_type === 'issue') return `Issue ${send.target_ref ?? ''}`;
  if (send.target_type === 'news_post') return `Post ${send.target_ref ?? ''}`;
  return 'The app';
};

const retryable = (outcome: SendOutcome) => outcome === 'failed' || outcome === 'unknown';

export function SendLogPage({ api, read }: Props) {
  const [filter, setFilter] = useState<SendOutcome | ''>('');
  const { items: sends, setItems: setSends, loading, more, busy, message, status, act } = usePagedList(
    (cursor) => listSends(api, { outcome: filter || undefined, cursor }),
    [api, filter],
  );
  // Without the names, the identifier is shown instead.
  const { data: names } = usePageRequest(
    async () => Object.fromEntries((await read.notificationCategories()).map((category) => [category.category_id, category.name])),
    [read],
  );

  function retry(send: SendRecord) {
    const update = (change: Partial<SendRecord>) => setSends((all) => all.map((item) => (item.send_id === send.send_id ? { ...item, ...change } : item)));
    return act(() => retryNotification(api, send.send_id), {
      done: ({ outcome }) => {
        update({ outcome, attempt_count: send.attempt_count + 1 });
        return LOG_TEXT.retried;
      },
      failed: ({ reason }) => {
        if (reason === 'PUSH_FAILED') update({ outcome: 'failed', attempt_count: send.attempt_count + 1 });
        if (reason === 'NOT_RETRYABLE') update({ outcome: 'accepted' });
      },
    });
  }

  return (
    <section>
      <PageHead title="Send log" eyebrow="Notifications">
        <Link className="button" to="/notifications/new">
          Send a notification
        </Link>
      </PageHead>
      <label className="toolbar">
        Show
        <select value={filter} onChange={(e) => setFilter(e.target.value as SendOutcome | '')}>
          <option value="">All</option>
          {(Object.keys(OUTCOME_LABELS) as SendOutcome[]).map((outcome) => (
            <option key={outcome} value={outcome}>
              {OUTCOME_LABELS[outcome]}
            </option>
          ))}
        </select>
      </label>
      <Alert text={message} />
      {status && <p role="status">{status}</p>}
      {!loading && sends.length === 0 && !message && <p>{LOG_TEXT.empty}</p>}
      {sends.length > 0 && (
        <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th scope="col">Sent</th>
              <th scope="col">Category</th>
              <th scope="col">Title</th>
              <th scope="col">Opens</th>
              <th scope="col">Outcome</th>
              <th scope="col">Attempts</th>
              <th scope="col">Actions</th>
            </tr>
          </thead>
          <tbody>
            {sends.map((send) => (
              <tr key={send.send_id}>
                <td>{showTime(send.sent_at)}</td>
                <td>{names?.[send.category_id] ?? send.category_id}</td>
                <td>{send.title}</td>
                <td>{opens(send)}</td>
                <td>{OUTCOME_LABELS[send.outcome] ?? send.outcome}</td>
                <td>{send.attempt_count}</td>
                <td>
                  {retryable(send.outcome) && (
                    <button type="button" disabled={busy} onClick={() => void retry(send)}>
                      {`Retry ${send.title}`}
                    </button>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        </div>
      )}
      {loading && <p>Loading…</p>}
      {more && (
        <button type="button" className="secondary" onClick={more}>
          Load more
        </button>
      )}
    </section>
  );
}
