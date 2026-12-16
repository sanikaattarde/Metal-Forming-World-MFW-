// The functions' region (CFG-02, DEC-031). The database and the issue bucket of MFW's project were created in
// asia-south1 (Mumbai) on 15 December 2026, and their locations cannot change. A Storage trigger runs in its
// bucket's region, and callables next to the database avoid a round trip abroad, so every function runs there.
// The app (`app/lib/core/config/firebase_settings.dart`) and the admin panel (`admin/src/services.ts`) call the
// same region, and so do the backend tests (`backend/test/helpers.mjs`).
//
// index.ts imports this module before any function module, so the option is set before a function is defined.
import { setGlobalOptions } from 'firebase-functions/v2';

export const REGION = 'asia-south1';

setGlobalOptions({ region: REGION });
