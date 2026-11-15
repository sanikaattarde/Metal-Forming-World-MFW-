// SCR-W-02 Issues list (FR-ADMIN-011): published and unpublished issues through OP-15,
// newest publication date first, a page at a time. Shown as cover cards or as a table (PROVISIONAL look of
// 15 November 2026); the choice of view is kept in this browser, and is not personal data (CODING_STANDARDS.md
// section 15 item 5).
import { useCallback, useEffect, useState } from 'react';
import { Link, useLocation } from 'react-router';
import { AccessLost } from './adminApi';
import type { CallFn } from './adminApi';
import { listIssues } from './data';
import type { Issue, PublicationState } from './data';
import { describeError } from './describeError';
import { CoverThumb, IssueBadges, PageHead } from './ui';

type View = 'grid' | 'table';
const VIEW_KEY = 'mfw-admin-issues-view';

// Browser storage can be missing or refused; the grid is then the view.
const savedView = (): View => {
  try {
    return window.localStorage.getItem(VIEW_KEY) === 'table' ? 'table' : 'grid';
  } catch {
    return 'grid';
  }
};

const saveView = (view: View) => {
  try {
    window.localStorage.setItem(VIEW_KEY, view);
  } catch {
    // Kept for this visit only.
  }
};

interface Props {
  api: CallFn;
}

type Filter = 'all' | PublicationState;

export function IssuesPage({ api }: Props) {
  const [filter, setFilter] = useState<Filter>('all');
  const [issues, setIssues] = useState<Issue[]>([]);
  const [cursor, setCursor] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [message, setMessage] = useState<string | null>(null);
  const [view, setView] = useState<View>(savedView);
  // A notice handed over by the editor, such as after a deletion.
  const notice = (useLocation().state as { notice?: string } | null)?.notice ?? null;

  const load = useCallback(
    async (more: boolean, from: string | null) => {
      setLoading(true);
      setMessage(null);
      try {
        const page = await listIssues(api, { state: filter === 'all' ? undefined : filter, cursor: more ? from : null });
        setIssues((shown) => (more ? [...shown, ...page.items] : page.items));
        setCursor(page.next_cursor);
      } catch (error) {
        if (error instanceof AccessLost) return;
        setMessage(describeError(error));
      } finally {
        setLoading(false);
      }
    },
    [api, filter],
  );

  useEffect(() => {
    void load(false, null);
  }, [load]);

  const choose = (next: View) => {
    setView(next);
    saveView(next);
  };

  return (
    <section>
      <PageHead title="Issues">
        <Link className="button" to="/issues/new">
          New issue
        </Link>
      </PageHead>
      {notice && <p role="status">{notice}</p>}
      <div className="toolbar">
        <div className="field">
          <label htmlFor="issue-filter">Show</label>
          <select id="issue-filter" value={filter} onChange={(e) => setFilter(e.target.value as Filter)}>
            <option value="all">All issues</option>
            <option value="published">Published</option>
            <option value="unpublished">Unpublished</option>
          </select>
        </div>
        <div className="segmented" role="group" aria-label="View">
          <button type="button" aria-pressed={view === 'grid'} onClick={() => choose('grid')}>
            Covers
          </button>
          <button type="button" aria-pressed={view === 'table'} onClick={() => choose('table')}>
            Table
          </button>
        </div>
      </div>
      {message && (
        <p role="alert" className="message">
          {message}
        </p>
      )}
      {!loading && issues.length === 0 && !message && <p>No issues.</p>}
      {issues.length > 0 && view === 'grid' && (
        <ul className="issue-grid" aria-label="Issues">
          {issues.map((issue) => (
            <li className="issue-card" key={issue.issue_id}>
              {/* The title names the link; the date and the state describe it. */}
              <Link to={`/issues/${issue.issue_id}`} state={{ issue }} aria-labelledby={`title-${issue.issue_id}`} aria-describedby={`about-${issue.issue_id}`}>
                <CoverThumb issue={issue} />
                <span className="body">
                  <span className="title" id={`title-${issue.issue_id}`}>
                    {issue.title ?? '(no title)'}
                  </span>
                  <span className="about" id={`about-${issue.issue_id}`}>
                    <span className="date">{issue.publication_date ?? ''}</span> <IssueBadges issue={issue} />
                  </span>
                </span>
              </Link>
            </li>
          ))}
        </ul>
      )}
      {issues.length > 0 && view === 'table' && (
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th scope="col">
                  <span className="visually-hidden">Cover</span>
                </th>
                <th scope="col">Title</th>
                <th scope="col">Publication date</th>
                <th scope="col">State</th>
              </tr>
            </thead>
            <tbody>
              {issues.map((issue) => (
                <tr key={issue.issue_id}>
                  <td>
                    <CoverThumb issue={issue} />
                  </td>
                  <td>
                    <Link to={`/issues/${issue.issue_id}`} state={{ issue }}>
                      {issue.title ?? '(no title)'}
                    </Link>
                  </td>
                  <td>{issue.publication_date ?? ''}</td>
                  <td>
                    <IssueBadges issue={issue} />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
      {loading && <p>Loading…</p>}
      {!loading && cursor && (
        <div className="actions">
          <button type="button" className="secondary" onClick={() => void load(true, cursor)}>
            Show more
          </button>
        </div>
      )}
    </section>
  );
}
