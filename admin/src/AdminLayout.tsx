// The frame around every admin screen: MFW's logo, the side menu and sign-out (PROVISIONAL look of
// 15 November 2026; BRAND_REFERENCE.md, DESIGN_TOKENS.md). Below the website's tablet width (1024 px) the
// menu folds behind a Menu button in a top bar. MFW approves the look with the screens at M2 (OQ-63).
import { useEffect, useState } from 'react';
import { NavLink, Outlet, useLocation } from 'react-router';

interface Props {
  onSignOut: () => void;
  // The Admins entry, when switched on (MOD12-P3-T02).
  adminManagement?: boolean;
}

// MFW's logo as supplied (DEP-02), never redrawn or recoloured; only its size is set.
export const LOGO_SRC = '/brand/mfw-logo.png';
export const LOGO_ALT = 'Metal Forming World';

export function AdminLayout({ onSignOut, adminManagement = false }: Props) {
  const [open, setOpen] = useState(false);
  const { pathname } = useLocation();

  // Choosing a screen closes the folded menu.
  useEffect(() => setOpen(false), [pathname]);

  return (
    <div className={open ? 'admin menu-open' : 'admin'}>
      <header className="admin-topbar">
        <img src={LOGO_SRC} alt={LOGO_ALT} />
        <button type="button" className="secondary" aria-expanded={open} aria-controls="admin-menu" onClick={() => setOpen((o) => !o)}>
          {open ? 'Close menu' : 'Menu'}
        </button>
      </header>
      <aside className="admin-menu" id="admin-menu">
        <div className="admin-brand">
          <img src={LOGO_SRC} alt={LOGO_ALT} />
          <h1 className="eyebrow">Admin panel</h1>
        </div>
        <nav aria-label="Admin sections">
          <NavLink to="/" end>
            Dashboard
          </NavLink>
          <NavLink to="/issues">Issues</NavLink>
          <NavLink to="/categories">Categories</NavLink>
          <NavLink to="/news">News</NavLink>
          <NavLink to="/notifications">Notifications</NavLink>
          <NavLink to="/readers">Readers</NavLink>
          {adminManagement && <NavLink to="/admins">Admins</NavLink>}
        </nav>
        <button type="button" className="secondary sign-out" onClick={onSignOut}>
          Sign out
        </button>
      </aside>
      <main className="admin-main">
        <Outlet />
      </main>
    </div>
  );
}
