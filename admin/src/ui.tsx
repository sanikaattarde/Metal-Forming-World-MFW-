// Small shared pieces of the panel's look (PROVISIONAL, 15 November 2026; styles.css).
import type { ReactNode } from 'react';
import type { Issue } from './data';

// A page heading with the website's short red rule under it, and the page's main actions beside it.
export function PageHead({ title, eyebrow, children }: { title: string; eyebrow?: string; children?: ReactNode }) {
  return (
    <div className="page-head">
      <div>
        {eyebrow && <p className="eyebrow">{eyebrow}</p>}
        <h2>{title}</h2>
      </div>
      {children && <div className="actions">{children}</div>}
    </div>
  );
}

// An issue's cover at the size given by the stylesheet, or a plain box saying there is none.
export function CoverThumb({ issue }: { issue: Pick<Issue, 'cover_url' | 'title'> }) {
  return issue.cover_url ? (
    <img className="cover-thumb" src={issue.cover_url} alt="" loading="lazy" />
  ) : (
    <span className="cover-thumb cover-empty" aria-hidden="true">
      No cover
    </span>
  );
}

// What an issue still needs before it can be published, as OP-21 checks it.
export const missingFor = (issue: Issue) => ({
  cover: !issue.cover_path,
  file: !issue.current_revision,
});

export function IssueBadges({ issue }: { issue: Issue }) {
  const published = issue.publication_state === 'published';
  const missing = missingFor(issue);
  return (
    <span className="badges">
      <span className={published ? 'badge published' : 'badge'}>{published ? 'Published' : 'Unpublished'}</span>
      {missing.cover && <span className="badge warning">No cover</span>}
      {missing.file && <span className="badge warning">No PDF</span>}
    </span>
  );
}
