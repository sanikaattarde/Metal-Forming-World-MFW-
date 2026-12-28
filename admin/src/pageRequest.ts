// How a page of the panel asks the server. A page says what to ask for and what to show; this holds the rest: what is
// loading or busy, the alert and the status text, the panel's words for a refusal, and the next page of a list.
//
// Two rules hold for every page. A late answer changes nothing: neither one to an earlier question (a filter changed
// since), nor one for a page that has gone. And when access has ended (AccessLost), the page stays as it is until the
// sign-in page replaces it.
import { useCallback, useEffect, useRef, useState } from 'react';
import type { DependencyList, Dispatch, SetStateAction } from 'react';
import { AccessLost } from './adminApi';
import { describeError, refusalOf } from './describeError';
import type { Refusal } from './describeError';

interface Notice {
  // For the page's role="alert" and its role="status".
  message: string | null;
  status: string | null;
}

type Text = string | null | undefined | void;

interface ActionOptions<R> {
  // After the reply. What it returns is the status text.
  done?: (reply: R) => Text;
  // After a refusal. What it returns replaces the panel's usual words for it.
  failed?: (refusal: Refusal, error: unknown) => Text;
  // Reads the page's data again before the action ends.
  reload?: boolean;
}

interface LoadOptions<T> {
  // What the page already has, null included. Nothing is then asked until `reload`.
  initial?: T | null;
  // Shown for every failed load, in place of the words for the refusal.
  loadFailed?: string;
}

export interface PageRequest<T> extends Notice {
  // The last answer. A load that fails keeps it.
  data: T | null;
  setData: Dispatch<SetStateAction<T | null>>;
  loading: boolean;
  reload: () => Promise<void>;
  // One action at a time: while it is busy, another does nothing.
  busy: boolean;
  act: <R>(ask: () => Promise<R>, options?: ActionOptions<R>) => Promise<void>;
  // For what the page finds out itself, such as a file of the wrong type. A text left out stays.
  say: (notice: Partial<Notice>) => void;
}

type Merge<T> = (shown: T | null, reply: T) => T;

function useRequests<T>(first: () => Promise<T>, deps: DependencyList, { initial, loadFailed }: LoadOptions<T> = {}) {
  // A new function when `deps` change, so it also names the question that `data` answers.
  const ask = useCallback(first, deps);
  const [data, setData] = useState<T | null>(initial ?? null);
  const [answered, setAnswered] = useState<unknown>(() => (initial === undefined ? null : ask));
  const [busy, setBusy] = useState(false);
  const [notice, setNotice] = useState<Notice>({ message: null, status: null });
  const newest = useRef({ ask, turn: 0 });
  const acting = useRef(false);
  const gone = useRef(false);

  const say = useCallback((change: Partial<Notice>) => setNotice((current) => ({ ...current, ...change })), []);

  const load = useCallback(
    async (request?: () => Promise<T>, merge: Merge<T> = (_shown, reply) => reply) => {
      const asked = newest.current.ask;
      const turn = ++newest.current.turn;
      const late = () => turn !== newest.current.turn;
      setAnswered(null);
      say({ message: null });
      try {
        const reply = await (request ?? asked)();
        if (late()) return;
        setData((shown) => merge(shown, reply));
      } catch (error) {
        if (late() || error instanceof AccessLost) return;
        say({ message: loadFailed ?? describeError(error) });
      }
      setAnswered(() => asked);
    },
    [say, loadFailed],
  );

  useEffect(() => {
    newest.current.ask = ask;
    if (answered !== ask) void load();
    return () => {
      newest.current.turn += 1;
    };
    // `answered` matters only when the question changes: a page that has its data asks nothing at first.
  }, [ask, load]);

  useEffect(() => {
    gone.current = false;
    return () => {
      gone.current = true;
    };
  }, []);

  async function act<R>(request: () => Promise<R>, { done, failed, reload = false }: ActionOptions<R> = {}) {
    if (acting.current) return;
    acting.current = true;
    setBusy(true);
    say({ message: null, status: null });
    try {
      const reply = await request();
      if (gone.current) return;
      const status = done?.(reply);
      if (status) say({ status });
      if (reload) await load();
    } catch (error) {
      if (gone.current || error instanceof AccessLost) return;
      say({ message: failed?.(refusalOf(error), error) || describeError(error) });
    }
    acting.current = false;
    setBusy(false);
  }

  return { ...notice, data, setData, loading: answered !== ask, reload: useCallback(() => load(), [load]), busy, act, say, load };
}

// What a page loads and what it does, with one alert and one status between them. `ask` runs when the page opens and
// again when `deps` change.
export const usePageRequest: <T>(ask: () => Promise<T>, deps: DependencyList, options?: LoadOptions<T>) => PageRequest<T> = useRequests;

interface Page<T> {
  items: T[];
  next_cursor: string | null;
}

export interface PagedList<T> extends Pick<PageRequest<unknown>, 'loading' | 'busy' | 'message' | 'status' | 'act'> {
  items: T[];
  setItems: (change: (items: T[]) => T[]) => void;
  // Adds the next page. Null while a page is being read, and after the last one.
  more: (() => void) | null;
}

// The same for a list that the server gives a page at a time. `ask` gets the cursor, null for the first page.
export function usePagedList<T>(ask: (cursor: string | null) => Promise<Page<T>>, deps: DependencyList): PagedList<T> {
  const { data, setData, load, loading, busy, message, status, act } = useRequests(() => ask(null), deps);
  const cursor = data?.next_cursor ?? null;
  const add: Merge<Page<T>> = (shown, page) => ({ ...page, items: [...(shown?.items ?? []), ...page.items] });
  return {
    items: data?.items ?? [],
    setItems: (change) => setData((shown) => shown && { ...shown, items: change(shown.items) }),
    more: loading || cursor === null ? null : () => void load(() => ask(cursor), add),
    loading,
    busy,
    message,
    status,
    act,
  };
}
