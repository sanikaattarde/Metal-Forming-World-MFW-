// The dashboard, the first screen after sign-in (PROPOSED, 15 November 2026: the screen inventory has no
// SCR-W entry for it; MFW sees it at M2). Counts of issues by state and of issues not ready to publish, the
// latest issues and notification sends, and shortcuts. It reads OP-15 and OP-27 only and changes nothing.
import { useEffect, useState } from 'react';
import { Link } from 'react-router';
import { AccessLost } from './adminApi';
import type { CallFn } from './adminApi';
import { issuesForDashboard, listSends } from './data';
import type { Issue, SendRecord } from './data';
import { describeError } from './describeError';
import { OUTCOME_LABELS, showTime } from './SendLogPage';
import { CoverThumb, IssueBadges, missingFor, PageHead } from './ui';

interface Props {
  api: CallFn;
}

// PLACEHOLDER. How many recent issues and sends the dashboard lists.
export const PLACEHOLDER_RECENT_ITEMS = 5;

export const DASHBOARD_TEXT = {
  published: 'Published issues',
  unpublished: 'Unpublished issues',
  notReady: 'Not ready to publish',
  notReadyNote: 'Missing a cover or a PDF',
  noIssues: 'No issues yet. Start with New issue.',
  noSends: 'No notifications sent yet.',
  sendsFailed: 'The notification sends could not be loaded.',
} as const;

const count = (n: number, complete: boolean) => (complete ? String(n) : `${n}+`);

export function DashboardPage({ api }: Props) {
  const [issues, setIssues] = useState<{ issues: Issue[]; complete: boolean } | null>(null);
  const [sends, setSends] = useState<SendRecord[] | null>(null);
  const [message, setMessage] = useState<string | null>(null);
  const [sendsMessage, setSendsMessage] = useState<string | null>(null);

  useEffect(() => {
    issuesForDashboard(api).then(setIssues, (error) => {
      if (!(error instanceof AccessLost)) setMessage(describeError(error));
    });
    listSends(api).then(
      (page) => setSends(page.items.slice(0, PLACEHOLDER_RECENT_ITEMS)),
      (error) => {
        if (!(error instanceof AccessLost)) setSendsMessage(DASHBOARD_TEXT.sendsFailed);
      },
    );
  }, [api]);

  const all = issues?.issues ?? [];
  const complete = issues?.complete ?? true;
  const published = all.filter((i) => i.publication_state === 'published').length;
  const notReady = all.filter((i) => i.publication_state !== 'published' && (missingFor(i).cover || missingFor(i).file)).length;

  return (
    <section>
      <PageHead title="Dashboard" eyebrow="Metal Forming World">
        <Link className="button" to="/issues/new">
          New issue
        </Link>
        <Link className="button secondary" to="/notifications/new">
          Send a notification
        </Link>
      </PageHead>

      {message && (
        <p role="alert" className="message">
          {message}
        </p>
      )}

      <div className="stats" aria-busy={issues === null}>
        <Link className="stat" to="/issues">
          <span className="value">{issues ? count(published, complete) : '…'}</span>{' '}
          {DASHBOARD_TEXT.published}
        </Link>
        <Link className="stat" to="/issues">
          <span className="value">{issues ? count(all.length - published, complete) : '…'}</span>{' '}
          {DASHBOARD_TEXT.unpublished}
        </Link>
        <Link className={notReady > 0 ? 'stat attention' : 'stat'} to="/issues">
          <span className="value">{issues ? count(notReady, complete) : '…'}</span>{' '}
          {DASHBOARD_TEXT.notReady}
          <span className="note"> · {DASHBOARD_TEXT.notReadyNote}</span>
        </Link>
      </div>

      <div className="dashboard-grid">
        <div className="card">
          <h3>Latest issues</h3>
          {issues && all.length === 0 && <p>{DASHBOARD_TEXT.noIssues}</p>}
          <ul className="recent" aria-label="Latest issues">
            {all.slice(0, PLACEHOLDER_RECENT_ITEMS).map((issue) => (
              <li key={issue.issue_id}>
                <CoverThumb issue={issue} />
                <div className="grow">
                  <Link to={`/issues/${issue.issue_id}`} state={{ issue }}>
                    {issue.title ?? '(no title)'}
                  </Link>
                  <div className="meta">{issue.publication_date ?? ''}</div>
                </div>
                <IssueBadges issue={issue} />
              </li>
            ))}
          </ul>
          <p>
            <Link to="/issues">All issues</Link>
          </p>
        </div>

        <div className="card">
          <h3>Latest notifications</h3>
          {sendsMessage && <p className="note">{sendsMessage}</p>}
          {sends && sends.length === 0 && <p>{DASHBOARD_TEXT.noSends}</p>}
          <ul className="recent" aria-label="Latest notifications">
            {(sends ?? []).map((send) => (
              <li key={send.send_id}>
                <div className="grow">
                  <strong>{send.title}</strong>
                  <div className="meta">
                    {showTime(send.sent_at)} · {OUTCOME_LABELS[send.outcome] ?? send.outcome}
                  </div>
                </div>
              </li>
            ))}
          </ul>
          <p>
            <Link to="/notifications">Send log</Link>
          </p>
        </div>
      </div>
    </section>
  );
}
