// The functions' region (CFG-02, DEC-031). The database and the issue bucket of MFW's project are in
// asia-south1 (Mumbai), and their locations cannot change. A Storage trigger runs in its
// bucket's region, and callables next to the database avoid a round trip abroad, so every function runs there.
// The app (`app/lib/core/config/firebase_settings.dart`) and the admin panel (`admin/src/services.ts`) call the
// same region, and so do the backend tests (`backend/test/helpers.mjs`).
//
// index.ts imports this module before any function module, so the option is set before a function is defined.
import { setGlobalOptions } from 'firebase-functions/v2';

export const REGION = 'asia-south1';

// Every function gets the CPU share that goes with its memory (`gcf_gen1`: about 0.17 vCPU at the default
// 256 MiB) instead of a whole vCPU, and so serves one request at a time. The project's Cloud Run quota in
// asia-south1 is 20 vCPU at once (CLOUD_ACCESS_SETUP_CHECKLIST.md section 2.4); with a whole vCPU each, the
// 26 functions could not all have an instance, and a busy hour would be refused for quota.
export const CPU = 'gcf_gen1';

setGlobalOptions({ region: REGION, cpu: CPU });
