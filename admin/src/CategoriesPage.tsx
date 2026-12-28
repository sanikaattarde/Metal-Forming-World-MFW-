// SCR-W-05 Categories (FR-ADMIN-010): issue categories only, through OP-17 and OP-18.
// Segments and notification categories are seeded by the developers (GS-Q47, GS-Q56). A category in use
// cannot be deleted, and deleting asks for confirmation first. PROVISIONAL look of 15 November 2026.
import { useRef, useState } from 'react';
import type { FormEvent } from 'react';
import type { CallFn } from './adminApi';
import { deleteCategory, newRequestId, saveCategory } from './data';
import type { Category, Reads } from './data';
import { usePageRequest } from './pageRequest';
import { Alert, PageHead } from './ui';

interface Props {
  api: CallFn;
  read: Reads;
}

interface Row extends Category {
  typedName: string;
  typedOrder: string;
}

export function CategoriesPage({ api, read }: Props) {
  // Each category with what its two inputs hold.
  const { data, setData, busy, message, status, act } = usePageRequest(
    async () => (await read.categories()).map((c): Row => ({ ...c, typedName: c.name, typedOrder: String(c.display_order) })),
    [read],
    { loadFailed: 'The categories could not be loaded.' },
  );
  const categories = data ?? [];
  const [newName, setNewName] = useState('');
  const [newOrder, setNewOrder] = useState('');
  const [confirmingDelete, setConfirmingDelete] = useState<string | null>(null);
  // One request identifier per new category, so a retry finds the record the first try made (OP-17).
  const createRequest = useRef(newRequestId());

  // An order that is not a whole number is sent as typed, so the server names the field.
  const orderOf = (text: string) => (/^-?\d+$/.test(text.trim()) ? Number(text.trim()) : (text as unknown as number));

  function add(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const nextOrder = newOrder.trim() === '' ? Math.max(0, ...categories.map((c) => c.display_order)) + 1 : orderOf(newOrder);
    void act(() => saveCategory(api, { name: newName, display_order: nextOrder }, createRequest.current), {
      done: () => {
        setNewName('');
        setNewOrder('');
        createRequest.current = newRequestId();
        return 'Category added.';
      },
      reload: true,
    });
  }

  const save = (c: Row) =>
    act(() => saveCategory(api, { category_id: c.category_id, name: c.typedName, display_order: orderOf(c.typedOrder) }), {
      done: () => 'Category saved.',
      reload: true,
    });

  function remove(c: Row) {
    setConfirmingDelete(null);
    void act(() => deleteCategory(api, c.category_id), { done: () => 'Category deleted.', reload: true });
  }

  return (
    <section>
      <PageHead title="Categories" eyebrow="Issues" />
      <p>Issue categories. Segments and notification categories are set up by the developers.</p>
      {categories.length === 0 ? (
        <p>No categories.</p>
      ) : (
        <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th scope="col">Name</th>
              <th scope="col">Order</th>
              <th scope="col">Actions</th>
            </tr>
          </thead>
          <tbody>
            {categories.map((c) => {
              const type = (change: Partial<Row>) => setData((all) => all && all.map((row) => (row.category_id === c.category_id ? { ...row, ...change } : row)));
              return (
                <tr key={c.category_id}>
                  <td>
                    <input aria-label={`Name of ${c.name}`} value={c.typedName} onChange={(e) => type({ typedName: e.target.value })} />
                  </td>
                  <td>
                    <input aria-label={`Order of ${c.name}`} inputMode="numeric" value={c.typedOrder} onChange={(e) => type({ typedOrder: e.target.value })} />
                  </td>
                  <td>
                    <button type="button" className="secondary" disabled={busy} onClick={() => void save(c)}>
                      Save
                    </button>
                    {confirmingDelete === c.category_id ? (
                      <>
                        <button type="button" className="danger" disabled={busy} onClick={() => remove(c)}>
                          {`Confirm delete of ${c.name}`}
                        </button>
                        <button type="button" className="secondary" onClick={() => setConfirmingDelete(null)}>
                          Cancel
                        </button>
                      </>
                    ) : (
                      <button type="button" className="danger" disabled={busy} onClick={() => setConfirmingDelete(c.category_id)}>
                        {`Delete ${c.name}`}
                      </button>
                    )}
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
        </div>
      )}

      <form className="card" onSubmit={add}>
        <h3>New category</h3>
        <label htmlFor="new-category-name">Name</label>
        <input id="new-category-name" value={newName} onChange={(e) => setNewName(e.target.value)} />
        <label htmlFor="new-category-order">Order (optional; after the last if empty)</label>
        <input id="new-category-order" inputMode="numeric" value={newOrder} onChange={(e) => setNewOrder(e.target.value)} />
        <button type="submit" disabled={busy}>
          Add category
        </button>
      </form>

      {status && <p role="status">{status}</p>}
      <Alert text={message} />
    </section>
  );
}
