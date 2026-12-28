// The one way to declare an operation that a client calls (SC-22 objective (d), SEC-CHK-20, OQ-60, PROPOSED).
// A browser call is answered only for the admin panel's own addresses. The app is a native client and sends no
// Origin header, so its calls pass. `onCall` allows every origin unless it is told otherwise, and
// `setGlobalOptions` does not change that (firebase-functions 7.4.0), so the setting is made here, and a test
// calls every exported operation from an origin that is not allowed (U13).
//
// Cross-origin headers only stop a browser from reading a reply, so the server also refuses the call itself
// before any of the operation runs. This is not a sign-in check: a client that is not a browser can send any Origin
// or none, and every operation still checks the caller.
import { onCall } from 'firebase-functions/v2/https';
import type { CallableRequest } from 'firebase-functions/v2/https';
import { originNotAllowed } from './errors.js';
import { logSecurityRefusals } from './safeLog.js';
import { onEmulators } from './signedLinks.js';

// The panel on a developer's computer: the Vite dev server, the Hosting emulator and the Vite preview
// (admin/vite.config.mjs, firebase.json).
const LOCAL_PANEL_PORTS = [5173, 5050, 4173];
const LOCAL_ORIGINS = LOCAL_PANEL_PORTS.flatMap((port) => [`http://127.0.0.1:${port}`, `http://localhost:${port}`]);

// The two Hosting addresses of the project, as in storage-cors.json, and the local panel on the emulators only.
// With no project named, no browser origin is allowed. A custom domain (DEPLOYMENT_PLAN.md section 7.5) is added
// here and in storage-cors.json.
export function allowedOrigins(projectId: string | undefined, emulated: boolean): string[] {
  const hosting = projectId ? [`https://${projectId}.web.app`, `https://${projectId}.firebaseapp.com`] : [];
  return emulated ? [...hosting, ...LOCAL_ORIGINS] : hosting;
}

const ORIGINS = allowedOrigins(process.env.GCLOUD_PROJECT, onEmulators());

export function callable<T>(operation: string, handler: (request: CallableRequest) => Promise<T>) {
  return onCall({ cors: ORIGINS }, async (request) => {
    const origin = request.rawRequest.headers.origin;
    if (origin !== undefined && !ORIGINS.includes(origin)) {
      await logSecurityRefusals(operation, request.auth?.uid, () => Promise.reject(originNotAllowed()));
    }
    return handler(request);
  });
}
