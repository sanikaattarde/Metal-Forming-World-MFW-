// The admin panel: the sign-in page, and the admin screens after sign-in. The role check
// calls OP-14 (MOD12-P2-T01). The session ends when access is lost: when any server operation refuses the
// account as no longer an admin, and when the panel comes back into focus and OP-14 says so.
import { useCallback, useEffect, useMemo, useState } from 'react';
import { Navigate, Route, Routes } from 'react-router';
import { AdminLayout, LOGO_ALT, LOGO_SRC } from './AdminLayout';
import { adminApi } from './adminApi';
import { CategoriesPage } from './CategoriesPage';
import { DashboardPage } from './DashboardPage';
import { IssueEditorRoute } from './IssueEditor';
import { IssuesPage } from './IssuesPage';
import { MESSAGES } from './messages';
import { AdminsPage } from './AdminsPage';
import { NewsPage } from './NewsPage';
import { RegisteredUsersPage } from './RegisteredUsersPage';
import { SendLogPage } from './SendLogPage';
import { SendNotificationPage } from './SendNotificationPage';
import type { Services } from './services';
import { SignInPage } from './SignInPage';

interface Props {
  // null: no services exist, because the build has no project configuration and the page is not served
  // from a local address, or because the build's configuration is unusable.
  services: Services | null;
  // What to say when there are no services. The default is the no-configuration notice.
  unavailableNotice?: string;
}

export function App({ services, unavailableNotice = MESSAGES.notConfigured }: Props) {
  const [signedIn, setSignedIn] = useState(false);
  const [notice, setNotice] = useState<string | null>(null);

  const endSession = useCallback(
    (reason: string | null) => {
      if (!services) return;
      void services.signOut().finally(() => {
        setNotice(reason);
        setSignedIn(false);
      });
    },
    [services],
  );

  const api = useMemo(() => (services ? adminApi(services.call, () => endSession(MESSAGES.accessEnded)) : null), [services, endSession]);

  // Coming back to the panel checks the role again, so an admin removed while away is signed out.
  useEffect(() => {
    if (!signedIn || !services) return;
    const recheck = () => {
      services.roleCheck({ uid: '' }).then(
        (stillAdmin) => {
          if (!stillAdmin) endSession(MESSAGES.accessEnded);
        },
        () => undefined,
      );
    };
    window.addEventListener('focus', recheck);
    return () => window.removeEventListener('focus', recheck);
  }, [signedIn, services, endSession]);

  if (!services || !api) {
    return (
      <main className="page">
        <div className="card">
          <img className="logo" src={LOGO_SRC} alt={LOGO_ALT} />
          <h1>Admin panel</h1>
          <p role="alert" className="message">
            {unavailableNotice}
          </p>
        </div>
      </main>
    );
  }

  if (signedIn) {
    return (
      <Routes>
        <Route element={<AdminLayout onSignOut={() => endSession(null)} adminManagement={services.adminManagement === true} />}>
          <Route index element={<DashboardPage api={api} />} />
          <Route path="/issues" element={<IssuesPage api={api} />} />
          <Route path="/issues/new" element={<IssueEditorRoute api={api} read={services.read} upload={services.upload} />} />
          <Route path="/issues/:issueId" element={<IssueEditorRoute api={api} read={services.read} upload={services.upload} />} />
          <Route path="/categories" element={<CategoriesPage api={api} read={services.read} />} />
          <Route path="/news" element={<NewsPage api={api} read={services.read} />} />
          <Route path="/notifications" element={<SendLogPage api={api} read={services.read} />} />
          <Route path="/notifications/new" element={<SendNotificationPage api={api} read={services.read} />} />
          <Route path="/readers" element={<RegisteredUsersPage api={api} read={services.read} saveText={services.saveText} />} />
          {services.adminManagement === true && <Route path="/admins" element={<AdminsPage api={api} />} />}
          <Route path="*" element={<Navigate to="/" replace />} />
        </Route>
      </Routes>
    );
  }

  return (
    <SignInPage
      key={notice ?? 'sign-in'}
      deps={services}
      notice={notice}
      onSignedIn={() => {
        setNotice(null);
        setSignedIn(true);
      }}
    />
  );
}
