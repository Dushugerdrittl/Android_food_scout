import { initializeApp } from "firebase-admin/app";

initializeApp();

export {
  beginGuestScanMigration,
  migrateGuestScanBatch,
} from "./guest_scan_migration";
