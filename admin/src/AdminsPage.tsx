// SCR-W-10 Admins (MOD12-P3-T02; FR-ADMIN-003, FR-ADMIN-004; GS-Q44): the active admins through OP-38, adding a
// verified reader by email address through OP-35, removing an admin through OP-37 with the address typed to
// confirm, and the recent changes through OP-39. SWITCHED OFF until MFW answers OQ-58 (DEC-027): the menu entry
// shows only in a build with VITE_ADMIN_MANAGEMENT=true, and the server refuses unless its own switch is on.
// PROVISIONAL. PROVISIONAL look of 15 November 2026; placeholder wording.
import { useState } from 'react';
import type { FormEvent } from 'react';
import type { CallFn } from './adminApi';
import { addAdmin, listAdminChanges, listAdmins, removeAdmin } from './data';
import type { AdminRow } from './data';
import { ERRORS } from './describeError';
import { usePageRequest } from './pageRequest';
import { Alert, PageHead } from './ui';

interface Props {
  api: CallFn;
}

export const ADMINS_TEXT = {
  notice: 'Every admin can add and remove admins. A removed admin is signed out and refused at once. At least one admin always remains.',
  added: (email: string) => `${email} is now an admin.`,
  removed: (email: string) => `${email} is no longer an admin.`,
  confirmLabel: (email: string) => `Type ${email} to confirm`,
  action: { admin_add: 'Added', admin_remove: 'Removed', bootstrap_admin: 'First admin' } as Record<string, string>,
} as const;

export function AdminsPage({ api }: Props) {
  const { data, busy, message, status, act } = usePageRequest(async () => {
    const [admins, changes] = await Promise.all([listAdmins(api), listAdminChanges(api)]);
    return { admins: admins.items, changes: changes.items };
  }, [api]);
  const { admins, changes } = data ?? { admins: [], changes: [] };
  const [email, setEmail] = useState('');
  const [removing, setRemoving] = useState<AdminRow | null>(null);
  const [typed, setTyped] = useState('');

  const run = (change: () => Promise<AdminRow>, done: (row: AdminRow) => string) =>
    act(change, {
      done: (row) => {
        setEmail('');
        setRemoving(null);
        setTyped('');
        return done(row);
      },
      failed: ({ code }) => (code === 'functions/not-found' ? ERRORS.noAccount : undefined),
      reload: true,
    });

  function add(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (busy || email.trim() === '') return;
    void run(() => addAdmin(api, email), (row) => ADMINS_TEXT.added(row.email ?? email.trim()));
  }

  const target = removing?.email ?? '';
  const confirmed = removing !== null && typed.trim().toLowerCase() === target.toLowerCase() && target !== '';

  return (
    <section>
      <PageHead title="Admins" eyebrow="Access" />
      <p>{ADMINS_TEXT.notice}</p>
      {status && <p role="status">{status}</p>}
      <Alert text={message} />
      <div className="card table-wrap">
      <table>
        <thead>
          <tr>
            <th scope="col">Email address</th>
            <th scope="col">Action</th>
          </tr>
        </thead>
        <tbody>
          {admins.map((row) => (
            <tr key={row.user_id}>
              <td>{row.email ?? row.user_id}</td>
              <td>
                <button type="button" className="secondary" disabled={busy} onClick={() => { setRemoving(row); setTyped(''); }}>
                  Remove
                </button>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
      </div>
      {removing && (
        <div className="card danger" role="group" aria-label="Confirm removal">
          <label htmlFor="remove-confirm">{ADMINS_TEXT.confirmLabel(target)}</label>
          <input id="remove-confirm" autoComplete="off" value={typed} onChange={(e) => setTyped(e.target.value)} />
          <button type="button" className="danger" disabled={busy || !confirmed} onClick={() => void run(() => removeAdmin(api, removing.user_id, typed), () => ADMINS_TEXT.removed(target))}>
            Remove admin
          </button>
          <button type="button" className="secondary" onClick={() => setRemoving(null)}>
            Cancel
          </button>
        </div>
      )}
      <form className="card" onSubmit={add}>
        <label htmlFor="new-admin">Add an admin by email address (a registered reader who has verified it)</label>
        <input id="new-admin" type="email" autoComplete="off" value={email} onChange={(e) => setEmail(e.target.value)} />
        <button type="submit" disabled={busy || email.trim() === ''}>
          Add admin
        </button>
      </form>
      <div className="card">
      <h3>Recent changes</h3>
      {changes.length === 0 ? (
        <p>No changes yet.</p>
      ) : (
        <ul className="list-plain">
          {changes.map((change) => (
            <li key={change.event_id}>
              {ADMINS_TEXT.action[change.action] ?? change.action} {change.occurred_at ? `${change.occurred_at.slice(0, 16).replace('T', ' ')} GMT` : ''}
            </li>
          ))}
        </ul>
      )}
      </div>
    </section>
  );
}
