// @vitest-environment jsdom
// How every page of the panel asks the server (pageRequest.ts): what runs, what is shown, and answers that come too
// late. First through the hooks, then through two screens.
import { act as settle, cleanup, fireEvent, renderHook, screen, waitFor } from '@testing-library/react';
import { afterEach, expect, test } from 'vitest';
import { AccessLost } from '../src/adminApi';
import type { CallFn } from '../src/adminApi';
import { ERRORS } from '../src/describeError';
import { usePagedList, usePageRequest } from '../src/pageRequest';
import { fakeDeps, serverError } from './fakes';
import { fakeServer, issueRecord, makePost, readerRow } from './fakeServer';
import { signedInApp } from './render';

afterEach(cleanup);

// An answer that arrives when the test says so.
function later<T>() {
  let answer!: (value: T) => void;
  let refuse!: (error: unknown) => void;
  const promise = new Promise<T>((resolve, reject) => {
    answer = resolve;
    refuse = reject;
  });
  return { promise, answer: (value: T) => settle(async () => answer(value)), refuse: (error: unknown) => settle(async () => refuse(error)) };
}

// ---- What a page loads ----

test('a page is loading from its first render until its answer is there', async () => {
  const first = later<string>();
  const seen: boolean[] = [];
  const { result } = renderHook(() => {
    const page = usePageRequest(() => first.promise, []);
    seen.push(page.loading);
    return page;
  });
  expect(seen[0]).toBe(true);
  await first.answer('ready');
  expect(result.current).toMatchObject({ data: 'ready', loading: false, busy: false, message: null, status: null });
});

test('a load that fails keeps what the page shows, and says why in the words of the panel or of the page', async () => {
  let asked = 0;
  const { result } = renderHook(() => usePageRequest(async () => { if (++asked > 1) throw serverError('unavailable', 'SITE_UNAVAILABLE'); return 'one'; }, []));
  await waitFor(() => expect(result.current.data).toBe('one'));
  await settle(() => result.current.reload());
  expect(result.current).toMatchObject({ data: 'one', loading: false, message: ERRORS.siteUnavailable });

  const own = renderHook(() => usePageRequest(() => Promise.reject(serverError('internal')), [], { loadFailed: 'Not read.' }));
  await waitFor(() => expect(own.result.current.message).toBe('Not read.'));
});

test('a page that already has its record asks for nothing until it reloads', async () => {
  let asked = 0;
  const { result } = renderHook(() => usePageRequest(async () => `asked ${++asked}`, [], { initial: 'handed over' }));
  expect(result.current).toMatchObject({ data: 'handed over', loading: false });
  expect(asked).toBe(0);
  await settle(() => result.current.reload());
  expect(result.current.data).toBe('asked 1');
});

test('the answer to an earlier question never replaces the answer to a newer one', async () => {
  const answers = { a: later<string>(), b: later<string>() };
  const { result, rerender } = renderHook(({ which }) => usePageRequest(() => answers[which].promise, [which]), { initialProps: { which: 'a' as 'a' | 'b' } });
  rerender({ which: 'b' });
  await answers.b.answer('newer');
  await answers.a.refuse(serverError('internal'));
  expect(result.current).toMatchObject({ data: 'newer', loading: false, message: null });
});

// ---- What a page does ----

test('an action is busy until it ends, runs once however often it is pressed, and shows its status', async () => {
  const save = later<number>();
  let sent = 0;
  const { result } = renderHook(() => usePageRequest(async () => 'page', []));
  await waitFor(() => expect(result.current.loading).toBe(false));
  const press = () => result.current.act(() => ((sent += 1), save.promise), { done: (reply) => `Saved ${reply}.` });
  await settle(async () => {
    void press();
    void press();
  });
  expect(sent).toBe(1);
  expect(result.current.busy).toBe(true);
  await save.answer(7);
  expect(result.current).toMatchObject({ busy: false, status: 'Saved 7.', message: null });
});

test('a refused action shows the panel\'s words, or the page\'s own when it has some, and clears the old status', async () => {
  const { result } = renderHook(() => usePageRequest(async () => 'page', []));
  await settle(() => result.current.act(async () => 1, { done: () => 'Saved.' }));
  const reasons: (string | undefined)[] = [];
  await settle(() => result.current.act(() => Promise.reject(serverError('aborted', 'STALE_RECORD')), { failed: ({ reason }) => void reasons.push(reason) }));
  expect(result.current).toMatchObject({ busy: false, status: null, message: ERRORS.stale });
  expect(reasons).toEqual(['STALE_RECORD']);
  await settle(() => result.current.act(() => Promise.reject(serverError('not-found')), { failed: ({ code }) => (code === 'functions/not-found' ? 'No such reader.' : undefined) }));
  expect(result.current.message).toBe('No such reader.');
});

test('an action that changes the page\'s data reads it again before it ends', async () => {
  let version = 0;
  const { result } = renderHook(() => usePageRequest(async () => ++version, []));
  await waitFor(() => expect(result.current.data).toBe(1));
  await settle(() => result.current.act(async () => undefined, { done: () => 'Added.', reload: true }));
  expect(result.current).toMatchObject({ data: 2, busy: false, status: 'Added.' });
});

test('when access has ended nothing more is shown: the panel is on its way to the sign-in page', async () => {
  const { result } = renderHook(() => usePageRequest(async () => 'page', []));
  await waitFor(() => expect(result.current.loading).toBe(false));
  await settle(async () => void result.current.act(() => Promise.reject(new AccessLost()), { failed: () => 'never shown' }));
  expect(result.current).toMatchObject({ message: null, status: null });

  const loading = renderHook(() => usePageRequest(() => Promise.reject(new AccessLost()), []));
  await settle(async () => undefined);
  expect(loading.result.current).toMatchObject({ message: null, data: null });
});

test('an action whose page has gone does nothing more', async () => {
  const save = later<number>();
  const after: string[] = [];
  const { result, unmount } = renderHook(() => usePageRequest(async () => 'page', []));
  await waitFor(() => expect(result.current.loading).toBe(false));
  await settle(async () => void result.current.act(() => save.promise, { done: () => void after.push('done') }));
  unmount();
  await save.answer(1);
  expect(after).toEqual([]);
});

// ---- A list in pages ----

test('a list adds the next page, and offers more only when there is more and nothing is being read', async () => {
  const cursors: (string | null)[] = [];
  const next = later<{ items: number[]; next_cursor: string | null }>();
  const { result } = renderHook(() =>
    usePagedList<number>((cursor) => (cursors.push(cursor), cursor === null ? Promise.resolve({ items: [1, 2], next_cursor: 'c-2' }) : next.promise), []),
  );
  expect(result.current).toMatchObject({ items: [], more: null, loading: true });
  await waitFor(() => expect(result.current.items).toEqual([1, 2]));
  await settle(async () => result.current.more!());
  expect(result.current).toMatchObject({ more: null, loading: true });
  // A change made while the next page is on its way stays.
  await settle(async () => result.current.setItems((items) => items.map((item) => item * 10)));
  await next.answer({ items: [3], next_cursor: null });
  expect(result.current).toMatchObject({ items: [10, 20, 3], more: null, loading: false });
  expect(cursors).toEqual([null, 'c-2']);
});

test('a next page that fails keeps the list and offers it again', async () => {
  const { result } = renderHook(() => usePagedList<number>(async (cursor) => { if (cursor) throw serverError('internal'); return { items: [1], next_cursor: 'c-1' }; }, []));
  await waitFor(() => expect(result.current.items).toEqual([1]));
  await settle(async () => result.current.more!());
  expect(result.current).toMatchObject({ items: [1], loading: false, message: ERRORS.other });
  expect(result.current.more).not.toBeNull();
});

// ---- On the screens ----

// A server whose replies to one operation wait for the test, in the order they were asked.
function slowly(call: CallFn, name: string) {
  const waiting: (() => Promise<void>)[] = [];
  const slow: CallFn = (asked, data) => {
    if (asked !== name) return call(asked, data);
    const reply = later<unknown>();
    waiting.push(async () => reply.answer(await call(asked, data)));
    return reply.promise;
  };
  return { slow, waiting };
}

test('the issues list shows the filter chosen last, also when the answer for the one before it comes later', async () => {
  const server = fakeServer({
    issues: [issueRecord({ issue_id: 'i-1', title: 'Out now', publication_state: 'published' }), issueRecord({ issue_id: 'i-2', title: 'Still a draft' })],
  });
  const { slow, waiting } = slowly(server.call, 'listIssuesForAdmin');
  await signedInApp(fakeDeps({ isAdmin: true, call: slow, read: server.read }), '/issues');
  await waitFor(() => expect(waiting).toHaveLength(1));
  fireEvent.change(screen.getByLabelText('Show'), { target: { value: 'published' } });
  await waitFor(() => expect(waiting).toHaveLength(2));
  await waiting[1]();
  await waiting[0]();
  expect(screen.getByText('Out now')).toBeTruthy();
  expect(screen.queryByText('Still a draft')).toBeNull();
});

test('the page buttons of the news screen stay in place while the next page is read, and go when it cannot be', async () => {
  const server = fakeServer({ posts: Array.from({ length: 25 }, (_, i) => makePost(i)) });
  await signedInApp(fakeDeps({ isAdmin: true, call: server.call, read: server.read }), '/news');
  await screen.findByText('Page 1 of 2');
  const next = screen.getByRole('button', { name: 'Next' });
  server.failNext('listWordPressPosts', serverError('unavailable', 'SITE_UNAVAILABLE'));
  fireEvent.click(next);
  expect(screen.getByRole('button', { name: 'Next' })).toBe(next);
  expect((await screen.findByRole('alert')).textContent).toBe(ERRORS.siteUnavailable);
  expect(screen.queryByRole('button', { name: 'Next' })).toBeNull();
});

test('an issue created after the admin has moved on does not pull them back to it', async () => {
  const server = fakeServer({ categories: [{ category_id: 'c1', name: 'Category one', display_order: 1 }] });
  const { slow, waiting } = slowly(server.call, 'saveIssue');
  await signedInApp(fakeDeps({ isAdmin: true, call: slow, read: server.read }), '/issues/new');
  await screen.findByRole('option', { name: 'Category one' });
  for (const [label, value] of [['Title', 'A title'], ['Description', 'A description'], ['Category', 'c1'], ['Publication date', '2026-11-01']]) {
    fireEvent.change(screen.getByLabelText(label), { target: { value } });
  }
  fireEvent.click(screen.getByRole('button', { name: 'Create issue' }));
  fireEvent.click(screen.getByRole('link', { name: 'Categories' }));
  await screen.findByRole('heading', { name: 'Categories' });
  await waiting[0]();
  expect(server.state.issues).toHaveLength(1);
  expect(screen.getByRole('heading', { name: 'Categories' })).toBeTruthy();
});

test('an export asked for before leaving the page is still handed over', async () => {
  const server = fakeServer({ readers: [readerRow(1)] });
  const { slow, waiting } = slowly(server.call, 'exportRegisteredUsers');
  const files: string[] = [];
  await signedInApp(fakeDeps({ isAdmin: true, call: slow, read: server.read, saveText: (name) => void files.push(name) }), '/readers');
  fireEvent.click(await screen.findByRole('button', { name: 'Export as CSV' }));
  fireEvent.click(screen.getByRole('link', { name: 'Categories' }));
  await screen.findByRole('heading', { name: 'Categories' });
  await waiting[0]();
  expect(files).toHaveLength(1);
});
