// OP-41 scheduledMaintenance (API_AND_BACKEND_CONTRACT.md section 6, DATABASE_AND_DATA_MODEL.md section 10.3).
// One schedule runs the tasks that exist, one after another, so the project needs one scheduler job. Each task
// is safe to repeat, and one that fails is logged and does not stop the next. The log holds counts only.
//
// OP-41 also lists tasks that have no code yet: unfinished uploads and old upload jobs, superseded revisions,
// orphaned reader records, records under a missing user, orphaned user records, orphaned news controls and old
// deleted-issue records. The remains of a deleted issue that could not be removed (removeIssueRemains) are not
// retried here either, because nothing records which issue still has some.
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { repairAdminCount } from './admin.js';
import type { Backend } from './admin.js';
import { finishDeletions } from './deletionCleanup.js';
import { markStaleSends } from './notifications.js';
import { logTask } from './safeLog.js';

const OPERATION = 'scheduledMaintenance';

export interface MaintenanceTask {
  name: string;
  run(backend: Backend): Promise<Record<string, number>>;
}

// The two short tasks come first, so a long queue of deletions cannot use up their time.
export const MAINTENANCE_TASKS: MaintenanceTask[] = [
  {
    name: 'repairAdminCount',
    run: async (backend) => {
      const report = await repairAdminCount(backend);
      return { active_admins: report.actual, corrected: Number(report.corrected), guard_missing: Number(report.guard_missing) };
    },
  },
  { name: 'markStaleSends', run: async ({ db }) => ({ marked: await markStaleSends(db) }) },
  { name: 'finishDeletions', run: async (backend) => ({ ...(await finishDeletions(backend)) }) },
];

// Runs every task in turn and returns the names of those that failed. An error's text is not logged, because it
// may hold an identifier or a path (SC-16).
export async function runMaintenance(backend: Backend, tasks: MaintenanceTask[] = MAINTENANCE_TASKS): Promise<string[]> {
  const failed: string[] = [];
  for (const { name, run } of tasks) {
    try {
      logTask({ operation: OPERATION, task: name, outcome: 'done', counts: await run(backend) });
    } catch {
      failed.push(name);
      logTask({ operation: OPERATION, task: name, outcome: 'failed' });
    }
  }
  return failed;
}

// PLACEHOLDERS, except that hourly is the documents' ASSUMPTION for two of the tasks. The deletion task is listed
// as daily; it runs hourly too, because one schedule is one billed job and an empty run is one small query.
// - 17 minutes past the hour, away from the busy full hour. India's time zone, where MFW is.
// - A run is stopped after 9 minutes, long before the next one starts, and one instance takes one request at a
//   time, so runs do not overlap. If two ever did, every task is safe to repeat.
// - No retry: the next hour is the retry.
export const SCHEDULE_OPTIONS = {
  schedule: '17 * * * *',
  timeZone: 'Asia/Kolkata',
  timeoutSeconds: 540,
  retryCount: 0,
  maxInstances: 1,
  concurrency: 1,
} as const;

export const scheduledMaintenance = onSchedule(SCHEDULE_OPTIONS, async () => {
  const failed = await runMaintenance({ db: getFirestore(), auth: getAuth() });
  // Shows the run as failed in Cloud Scheduler. Task names only.
  if (failed.length > 0) throw new Error(`maintenance tasks failed: ${failed.join(', ')}`);
});
