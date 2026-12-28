// Small shared pieces of the panel's look (PROVISIONAL, 15 November 2026; styles.css).
import type { ReactNode } from 'react';
import type { Issue, UploadJob } from './data';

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

// GMT, so that two admins see the same time.
export const showTime = (millis: number | null): string => (millis === null ? '' : `${new Date(millis).toISOString().slice(0, 16).replace('T', ' ')} GMT`);

export const megabytes = (bytes: number) => `${(bytes / (1024 * 1024)).toFixed(1)} MB`;

// What went wrong, read out at once by a screen reader.
export const Alert = ({ text }: { text: string | null }) =>
  text && (
    <p role="alert" className="message">
      {text}
    </p>
  );

// The uploads of an issue's PDF or cover, newest first.
export const UploadJobs = ({ caption, jobs, result }: { caption: string; jobs: UploadJob[]; result: (job: UploadJob) => string }) =>
  jobs.length > 0 && (
    <table>
      <caption>{caption}</caption>
      <thead>
        <tr>
          <th scope="col">Started</th>
          <th scope="col">Size</th>
          <th scope="col">Result</th>
        </tr>
      </thead>
      <tbody>
        {jobs.map((job) => (
          <tr key={job.job_id}>
            <td>{showTime(job.created_at)}</td>
            <td>{megabytes(job.declared_size_bytes)}</td>
            <td>{result(job)}</td>
          </tr>
        ))}
      </tbody>
    </table>
  );
