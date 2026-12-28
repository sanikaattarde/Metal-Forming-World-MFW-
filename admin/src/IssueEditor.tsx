// SCR-W-03 Issue editor (FR-ADMIN-009, FR-ADMIN-011): an issue's details through
// OP-16, and publish and unpublish through OP-21 and OP-22, each confirmed first (CODING_STANDARDS.md §15
// item 7). The cover and the PDF are uploaded in the sections below (SCR-W-04, MOD12-P2-T02); an issue is
// published only with both (OQ-22 working position of 14 November 2026, PROVISIONAL). An unpublished issue can be deleted for good through OP-30 once its title is typed
// (FR-ADMIN-012, MOD12-P3-T01; PROVISIONAL, OQ-21 working position GS-Q45). Two columns (PROVISIONAL look of
// 15 November 2026): the details on the left; publishing, the cover and the PDF on the right.
import { useRef, useState } from 'react';
import type { FormEvent } from 'react';
import { Link, useLocation, useNavigate, useParams } from 'react-router';
import type { CallFn } from './adminApi';
import { CoverSection } from './CoverSection';
import { createIssue, deleteIssue, findIssue, getUploadLimits, newRequestId, setPublished, updateIssue } from './data';
import type { Issue, IssueDetails, Reads } from './data';
import { IssueFileSection } from './IssueFileSection';
import { usePageRequest } from './pageRequest';
import type { FileSender } from './services';
import { Alert, PageHead } from './ui';

interface Props {
  api: CallFn;
  read: Reads;
  upload: FileSender;
}

interface Form {
  title: string;
  description: string;
  category_id: string;
  segment_ids: string[];
  publication_date: string;
  year: string;
  edition: string;
}

const EMPTY: Form = { title: '', description: '', category_id: '', segment_ids: [], publication_date: '', year: '', edition: '' };

const formOf = (issue: Issue): Form => ({
  title: issue.title ?? '',
  description: issue.description ?? '',
  category_id: issue.category_id ?? '',
  segment_ids: issue.segment_ids ?? [],
  publication_date: issue.publication_date ?? '',
  year: issue.year === null || issue.year === undefined ? '' : String(issue.year),
  edition: issue.edition ?? '',
});

// Empty optional fields are left out. A year that is not a whole number is sent as typed, so the server
// names the field (the panel's checks are a convenience only).
function detailsOf(form: Form): IssueDetails {
  const details: IssueDetails = {
    title: form.title,
    description: form.description,
    category_id: form.category_id,
    segment_ids: form.segment_ids,
    publication_date: form.publication_date,
  };
  if (form.year.trim() !== '') details.year = /^\d+$/.test(form.year.trim()) ? Number(form.year.trim()) : (form.year as unknown as number);
  if (form.edition.trim() !== '') details.edition = form.edition;
  return details;
}

export function IssueEditorRoute(props: Props) {
  const { issueId } = useParams();
  return <IssueByAddress key={issueId ?? 'new'} issueId={issueId ?? null} {...props} />;
}

// Finds the issue the address names, unless the list handed it over, and opens the editor on it.
function IssueByAddress({ issueId, ...props }: Props & { issueId: string | null }) {
  const handedOver = (useLocation().state as { issue?: Issue } | null)?.issue;
  const {
    data: issue,
    setData: setIssue,
    loading,
    reload,
    message,
  } = usePageRequest(async () => (issueId === null ? null : findIssue(props.api, issueId)), [props.api, issueId], {
    initial: issueId === null ? null : handedOver?.issue_id === issueId ? handedOver : undefined,
  });

  if (issueId === null || issue) return <IssueEditor issue={issue} onChange={setIssue} onAccepted={() => void reload()} {...props} />;
  if (loading) return <p>Loading…</p>;
  return (
    <section>
      <h2>Issue</h2>
      <Alert text={message ?? 'This issue was not found.'} />
    </section>
  );
}

interface EditorProps extends Props {
  // The record as the server last gave it; null for a new issue.
  issue: Issue | null;
  onChange: (issue: Issue) => void;
  // An accepted file or cover changed the record, so it is read again. The form keeps any change not yet saved.
  onAccepted: () => void;
}

function IssueEditor({ api, read, upload, issue, onChange, onAccepted }: EditorProps) {
  const navigate = useNavigate();
  const [form, setForm] = useState<Form>(issue ? formOf(issue) : EMPTY);
  const [confirming, setConfirming] = useState<'publish' | 'unpublish' | null>(null);
  const { data: categories, busy, message, status, act } = usePageRequest(() => read.categories(), [read], { loadFailed: 'The categories could not be loaded.' });
  const { data: segments } = usePageRequest(() => read.segments(), [read]);
  // The server's upload limits, to name them in the upload sections. Without them the sections still work.
  const { data: limits } = usePageRequest(async () => (issue ? getUploadLimits(api) : null), [api]);
  // One request identifier for the life of a new issue's form, so a retry after a lost reply finds the
  // record the first try made, instead of making a second one (OP-16).
  const createRequest = useRef(newRequestId());
  // The title typed to confirm a deletion, and one request identifier per attempt, so a retry after a lost
  // reply gets the first result instead of GONE (OP-30).
  const [typedTitle, setTypedTitle] = useState('');
  const deleteRequest = useRef(newRequestId());

  const field = (name: keyof Form) => (e: { target: { value: string } }) => setForm((f) => ({ ...f, [name]: e.target.value }));

  function save(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    void act(() => (issue ? updateIssue(api, issue, detailsOf(form)) : createIssue(api, createRequest.current, detailsOf(form))), {
      done: (result) => {
        setForm(formOf(result));
        if (issue) onChange(result);
        else navigate(`/issues/${result.issue_id}`, { replace: true, state: { issue: result } });
        return 'Saved.';
      },
    });
  }

  function changeState(current: Issue, publish: boolean) {
    if (busy) return;
    setConfirming(null);
    void act(() => setPublished(api, current.issue_id, publish), {
      done: (result) => {
        onChange(result);
        return publish ? 'Published.' : 'Unpublished.';
      },
    });
  }

  function remove({ issue_id, title }: Issue) {
    void act(() => deleteIssue(api, issue_id, typedTitle, deleteRequest.current), {
      done: () => {
        navigate('/issues', { replace: true, state: { notice: `“${title}” was deleted.` } });
      },
      failed: () => {
        deleteRequest.current = newRequestId();
      },
    });
  }

  const published = issue?.publication_state === 'published';

  // What OP-21 checks before publishing, shown as a list the admin can tick off.
  const checks = issue
    ? [
        { label: 'Title, description and category', done: Boolean(issue.title && issue.description && issue.category_id) },
        { label: 'Cover', done: Boolean(issue.cover_path) },
        { label: 'PDF file', done: Boolean(issue.current_revision) },
      ]
    : [];

  return (
    <section>
      <PageHead eyebrow="Issues" title={issue ? 'Edit issue' : 'New issue'}>
        <Link className="button secondary" to="/issues">
          All issues
        </Link>
      </PageHead>
      {issue && (
        <p className="note">
          State: <strong>{published ? 'Published' : 'Unpublished'}</strong>
          {issue.current_revision ? ` · File revision ${issue.current_revision}` : ' · No accepted file'}
          {issue.cover_path ? ' · Cover set' : ' · No cover'}
        </p>
      )}
      {status && <p role="status">{status}</p>}
      <Alert text={message} />

      <div className={issue ? 'editor' : undefined}>
        <div>
          <div className="card">
            <h3>Details</h3>
            <form onSubmit={save}>
          <label htmlFor="title">Title</label>
          <input id="title" value={form.title} onChange={field('title')} />
          <label htmlFor="description">Description</label>
          <textarea id="description" rows={4} value={form.description} onChange={field('description')} />
          <label htmlFor="category">Category</label>
          <select id="category" value={form.category_id} onChange={field('category_id')}>
            <option value="">Choose a category</option>
            {(categories ?? []).map((c) => (
              <option key={c.category_id} value={c.category_id}>
                {c.name}
              </option>
            ))}
          </select>
          {segments !== null && segments.length > 0 && (
            <fieldset>
              <legend>Segments</legend>
              {segments.map((s) => (
                <label key={s.segment_id}>
                  <input
                    type="checkbox"
                    checked={form.segment_ids.includes(s.segment_id)}
                    onChange={(e) =>
                      setForm((f) => ({
                        ...f,
                        segment_ids: e.target.checked ? [...f.segment_ids, s.segment_id] : f.segment_ids.filter((id) => id !== s.segment_id),
                      }))
                    }
                  />
                  {s.name}
                </label>
              ))}
            </fieldset>
          )}
          <label htmlFor="publication-date">Publication date</label>
          <input id="publication-date" type="date" value={form.publication_date} onChange={field('publication_date')} />
          <label htmlFor="year">Year (optional; the publication date's year if empty)</label>
          <input id="year" inputMode="numeric" value={form.year} onChange={field('year')} />
          <label htmlFor="edition">Edition (optional)</label>
          <input id="edition" value={form.edition} onChange={field('edition')} />
            <div className="actions">
              <button type="submit" disabled={busy}>
                {issue ? 'Save changes' : 'Create issue'}
              </button>
            </div>
          </form>
          </div>

          {issue && !published && (
            <section className="card danger" aria-labelledby="delete-heading">
              <h3 id="delete-heading">Delete permanently</h3>
              <p>
                This removes the issue, its PDF files and its cover for good, with readers&apos; bookmarks and favourites of it. A
                copy already downloaded is removed from a reader&apos;s phone the next time the app is online. This cannot be
                undone.
              </p>
              <div className="field">
                <label htmlFor="delete-confirm">Type the title, {issue.title}, to confirm</label>
                <input id="delete-confirm" autoComplete="off" value={typedTitle} onChange={(e) => setTypedTitle(e.target.value)} />
              </div>
              <div className="actions">
                <button type="button" className="danger" disabled={busy || typedTitle.trim() === '' || typedTitle.trim() !== (issue.title ?? '').trim()} onClick={() => remove(issue)}>
                  Delete permanently
                </button>
              </div>
            </section>
          )}
        </div>

        {issue && (
          <aside className="editor-side" aria-label="Publishing, cover and file">
            <section className="card" aria-labelledby="publishing-heading">
              <h3 id="publishing-heading">Publishing</h3>
              <ul className="checklist" aria-label="Needed to publish">
                {checks.map((check) => (
                  <li key={check.label} className={check.done ? 'done' : undefined}>
                    <span className="tick" aria-hidden="true">
                      {check.done ? '✓' : ''}
                    </span>
                    {check.label}
                    <span className="visually-hidden">{check.done ? ', done' : ', still needed'}</span>
                  </li>
                ))}
              </ul>
              {confirming === null && (
                <div className="actions">
                  <button type="button" className={published ? 'secondary' : undefined} disabled={busy} onClick={() => setConfirming(published ? 'unpublish' : 'publish')}>
                    {published ? 'Unpublish' : 'Publish'}
                  </button>
                </div>
              )}
              {confirming !== null && (
                <div role="group" aria-label="Confirm">
                  <p>{confirming === 'publish' ? 'Publish this issue? Readers will see it in the catalogue.' : 'Unpublish this issue? Readers will no longer see it, and no new download link is issued.'}</p>
                  <div className="actions">
                    <button type="button" onClick={() => changeState(issue, confirming === 'publish')}>
                      {confirming === 'publish' ? 'Confirm publish' : 'Confirm unpublish'}
                    </button>
                    <button type="button" className="secondary" onClick={() => setConfirming(null)}>
                      Cancel
                    </button>
                  </div>
                </div>
              )}
            </section>

            <CoverSection api={api} upload={upload} issueId={issue.issue_id} coverUrl={issue.cover_url ?? null} limits={limits} onAccepted={onAccepted} />

            <IssueFileSection api={api} upload={upload} issueId={issue.issue_id} hasFile={Boolean(issue.current_revision)} limits={limits} onAccepted={onAccepted} />
          </aside>
        )}
      </div>
    </section>
  );
}
