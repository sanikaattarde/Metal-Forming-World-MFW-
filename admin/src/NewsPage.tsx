// SCR-W-06 News controls (FR-ADMIN-013, FR-ADMIN-014): pick a WordPress post, hide it
// in the app, or mark it as breaking. Posts come through OP-24 on the server and the flags are saved through
// OP-23. The panel does not write or edit news. Marking a post as breaking sends no notification by itself:
// each post links to the send screen (SCR-W-07, OP-25), so AC-9.7 is met in two steps. PROVISIONAL look of 15 November 2026.
import { useState } from 'react';
import { Link } from 'react-router';
import type { CallFn } from './adminApi';
import { listPosts, setNewsControl } from './data';
import type { Reads } from './data';
import { usePageRequest } from './pageRequest';
import { Alert, PageHead } from './ui';

interface Props {
  api: CallFn;
  read: Reads;
}

interface Flags {
  is_hidden: boolean;
  is_breaking: boolean;
}

const NONE: Flags = { is_hidden: false, is_breaking: false };

export function NewsPage({ api, read }: Props) {
  const [page, setPage] = useState(1);
  const { data, setData, loading, busy, message, status, act } = usePageRequest(async () => {
    const [result, controls] = await Promise.all([listPosts(api, page), read.newsControls()]);
    const saved: Record<number, Flags> = Object.fromEntries(controls.map((c) => [c.wp_post_id, { is_hidden: c.is_hidden, is_breaking: c.is_breaking }]));
    return { page, result, saved, drafts: saved };
  }, [api, read, page]);
  // The page before stays while the next one is read, and goes if that one cannot be.
  const result = data && (loading || data.page === page) ? data.result : null;

  function save(postId: number) {
    const flags = data?.drafts[postId] ?? NONE;
    return act(() => setNewsControl(api, { wp_post_id: postId, ...flags }), {
      done: () => {
        setData((shown) => shown && { ...shown, saved: { ...shown.saved, [postId]: flags } });
        return 'Saved.';
      },
    });
  }

  const posts = result?.posts ?? [];
  const totalPages = result?.total_pages ?? null;
  const hasNext = totalPages === null ? posts.length === (result?.per_page ?? 0) && posts.length > 0 : page < totalPages;

  return (
    <section>
      <PageHead title="News" eyebrow="From the website" />
      <p>Hide a post in the app, or mark it as breaking. Marking a post as breaking does not send a notification: use Notify readers.</p>
      <Alert text={message} />
      {loading && <p>Loading…</p>}
      {!loading && result && posts.length === 0 && <p>No posts on this page.</p>}
      {posts.length > 0 && (
        <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th scope="col">Title</th>
              <th scope="col">Date</th>
              <th scope="col">Hidden</th>
              <th scope="col">Breaking</th>
              <th scope="col">Actions</th>
            </tr>
          </thead>
          <tbody>
            {posts.map((post) => {
              const draft = data?.drafts[post.id] ?? NONE;
              const current = data?.saved[post.id] ?? NONE;
              const changed = draft.is_hidden !== current.is_hidden || draft.is_breaking !== current.is_breaking;
              const set = (change: Partial<Flags>) => setData((shown) => shown && { ...shown, drafts: { ...shown.drafts, [post.id]: { ...draft, ...change } } });
              return (
                <tr key={post.id}>
                  <td>
                    {post.title}{' '}
                    <a href={post.link} target="_blank" rel="noopener noreferrer">
                      Open post
                    </a>{' '}
                    <Link to={`/notifications/new?post=${post.id}`}>Notify readers</Link>
                  </td>
                  <td>{post.date.slice(0, 10)}</td>
                  <td>
                    <input type="checkbox" aria-label={`Hide ${post.title}`} checked={draft.is_hidden} onChange={(e) => set({ is_hidden: e.target.checked })} />
                  </td>
                  <td>
                    <input type="checkbox" aria-label={`Mark ${post.title} as breaking`} checked={draft.is_breaking} onChange={(e) => set({ is_breaking: e.target.checked })} />
                  </td>
                  <td>
                    <button type="button" disabled={!changed || busy} onClick={() => void save(post.id)}>
                      {`Save ${post.title}`}
                    </button>
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
        </div>
      )}
      {result && (
        <p className="actions">
          <button type="button" className="secondary" disabled={loading || page <= 1} onClick={() => setPage((p) => p - 1)}>
            Previous
          </button>{' '}
          {totalPages === null ? `Page ${page}` : `Page ${page} of ${totalPages}`}{' '}
          <button type="button" className="secondary" disabled={loading || !hasNext} onClick={() => setPage((p) => p + 1)}>
            Next
          </button>
        </p>
      )}
      {status && <p role="status">{status}</p>}
    </section>
  );
}
