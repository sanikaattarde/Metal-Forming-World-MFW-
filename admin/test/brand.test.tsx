// @vitest-environment jsdom
// The panel's frame and the screens of the redesign (PROVISIONAL look of 15 November 2026): the logo, the
// side menu and its Menu button, the dashboard, the issues list's two views and the editor's publish
// checklist, against the in-memory stand-in server.
import { cleanup, fireEvent, screen, waitFor, within } from '@testing-library/react';
import { afterEach, beforeEach, expect, test } from 'vitest';
import { LOGO_ALT, LOGO_SRC } from '../src/AdminLayout';
import { DASHBOARD_TEXT } from '../src/DashboardPage';
import { fakeDeps, serverError } from './fakes';
import { fakeServer, issueRecord, sendRecord } from './fakeServer';
import { renderApp, signedInApp } from './render';

afterEach(cleanup);
beforeEach(() => window.localStorage.clear());

const ISSUES = [
  issueRecord({ issue_id: 'i-ready', title: 'Ready', publication_date: '2026-10-01', publication_state: 'published', current_revision: 1, cover_path: 'covers/i-ready/a', cover_url: 'https://covers.example.test/i-ready/a' }),
  issueRecord({ issue_id: 'i-nocover', title: 'No cover yet', publication_date: '2026-11-01', current_revision: 1 }),
  issueRecord({ issue_id: 'i-draft', title: 'Draft', publication_date: '2026-09-01', cover_path: 'covers/i-draft/a', cover_url: 'https://covers.example.test/i-draft/a' }),
];

const setUp = (server = fakeServer({ issues: ISSUES, sends: [sendRecord({ send_id: 's-1', title: 'New issue out' })] })) => ({
  server,
  deps: fakeDeps({ isAdmin: true, call: server.call, read: server.read }),
});

// ---- The logo ----

test('the sign-in page shows MFW\'s logo as supplied, above the heading', () => {
  renderApp(fakeDeps());
  const logo = screen.getByAltText(LOGO_ALT) as HTMLImageElement;
  expect(logo.getAttribute('src')).toBe(LOGO_SRC);
  expect(screen.getByRole('heading', { name: 'Admin sign-in' })).toBeTruthy();
});

test('the notice page without services shows the logo too', () => {
  renderApp(null, '/', 'No services.');
  expect(screen.getByAltText(LOGO_ALT)).toBeTruthy();
  expect(screen.getByRole('alert').textContent).toBe('No services.');
});

// ---- The frame ----

test('the menu marks the screen shown, and the Menu button folds it open and shut', async () => {
  const { deps } = setUp();
  await signedInApp(deps, '/issues');
  const menu = within(screen.getByRole('navigation', { name: 'Admin sections' }));
  await screen.findByRole('heading', { name: 'Issues' });
  expect(menu.getByRole('link', { name: 'Issues' }).className).toContain('active');
  expect(menu.getByRole('link', { name: 'Dashboard' }).className).not.toContain('active');

  const toggle = screen.getByRole('button', { name: 'Menu' });
  expect(toggle.getAttribute('aria-expanded')).toBe('false');
  fireEvent.click(toggle);
  expect(screen.getByRole('button', { name: 'Close menu' }).getAttribute('aria-expanded')).toBe('true');
  // Choosing a screen folds it again.
  fireEvent.click(menu.getByRole('link', { name: 'Categories' }));
  await waitFor(() => expect(screen.getByRole('button', { name: 'Menu' }).getAttribute('aria-expanded')).toBe('false'));
});

// ---- The dashboard (PROPOSED) ----

test('the dashboard counts issues by state and those not ready, and lists the latest issues and sends', async () => {
  const { deps } = setUp();
  await signedInApp(deps);
  await screen.findByRole('heading', { name: 'Dashboard' });
  await waitFor(() => expect(screen.getByRole('link', { name: `1 ${DASHBOARD_TEXT.published}` })).toBeTruthy());
  expect(screen.getByRole('link', { name: `2 ${DASHBOARD_TEXT.unpublished}` })).toBeTruthy();
  // The unpublished issues missing a cover or a PDF; the published one does not count.
  expect(screen.getByRole('link', { name: new RegExp(`^2 ${DASHBOARD_TEXT.notReady}`) })).toBeTruthy();

  const latest = within(screen.getByRole('list', { name: 'Latest issues' }));
  expect(latest.getAllByRole('link').map((l) => l.textContent)).toEqual(['No cover yet', 'Ready', 'Draft']);
  expect(within(screen.getByRole('list', { name: 'Latest notifications' })).getByText('New issue out')).toBeTruthy();
  expect(screen.getByRole('link', { name: 'New issue' }).getAttribute('href')).toBe('/issues/new');
  expect(screen.getByRole('link', { name: 'Send a notification' }).getAttribute('href')).toBe('/notifications/new');
});

test('the dashboard with no issues and no sends says so', async () => {
  const { deps } = setUp(fakeServer());
  await signedInApp(deps);
  expect(await screen.findByText(DASHBOARD_TEXT.noIssues)).toBeTruthy();
  expect(await screen.findByText(DASHBOARD_TEXT.noSends)).toBeTruthy();
});

test('a send log that cannot be read leaves the rest of the dashboard working', async () => {
  const { server, deps } = setUp();
  server.failNext('listNotificationSends', serverError('internal'));
  await signedInApp(deps);
  expect(await screen.findByText(DASHBOARD_TEXT.sendsFailed)).toBeTruthy();
  await waitFor(() => expect(screen.getByRole('link', { name: `1 ${DASHBOARD_TEXT.published}` })).toBeTruthy());
});

// ---- The issues list's two views ----

test('the issues list opens as cover cards with their state, and the table view is remembered', async () => {
  const { deps } = setUp();
  await signedInApp(deps, '/issues');
  const grid = within(await screen.findByRole('list', { name: 'Issues' }));
  const card = grid.getByRole('link', { name: 'No cover yet' });
  expect(card.getAttribute('aria-describedby')).toBe('about-i-nocover');
  expect(card.textContent).toContain('No cover');
  expect(card.textContent).not.toContain('No PDF');
  expect((grid.getByRole('link', { name: 'Ready' }).querySelector('img') as HTMLImageElement).src).toBe('https://covers.example.test/i-ready/a');

  fireEvent.click(screen.getByRole('button', { name: 'Table' }));
  expect(screen.queryByRole('list', { name: 'Issues' })).toBeNull();
  expect(screen.getByRole('table')).toBeTruthy();
  expect(screen.getByRole('button', { name: 'Table' }).getAttribute('aria-pressed')).toBe('true');
  expect(window.localStorage.getItem('mfw-admin-issues-view')).toBe('table');

  cleanup();
  await signedInApp(setUp().deps, '/issues');
  expect(await screen.findByRole('table')).toBeTruthy();
});

// ---- The editor ----

test('the editor\'s checklist shows what publishing still needs', async () => {
  const { deps } = setUp();
  await signedInApp(deps, '/issues/i-nocover');
  const list = within(await screen.findByRole('list', { name: 'Needed to publish' }));
  const items = list.getAllByRole('listitem');
  expect(items.map((i) => i.textContent)).toEqual([
    '✓Title, description and category, done',
    'Cover, still needed',
    '✓PDF file, done',
  ]);
  expect(items[1].className).not.toContain('done');
});

test('deleting is in its own danger card, with a button that is not the filled main style', async () => {
  const { deps } = setUp();
  await signedInApp(deps, '/issues/i-draft');
  const button = await screen.findByRole('button', { name: 'Delete permanently' });
  expect(button.className).toBe('danger');
  expect(button.closest('section')?.className).toBe('card danger');
});
