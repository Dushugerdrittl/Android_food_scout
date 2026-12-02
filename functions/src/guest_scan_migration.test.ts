import assert from "node:assert/strict";
import test from "node:test";

import {
  guestScanCopyId,
  guestScanDataForTarget,
  ticketDocumentId,
} from "./guest_scan_migration";

test("migration tickets are represented by a one-way SHA-256 digest", () => {
  const first = ticketDocumentId("random-secret-ticket");
  assert.equal(first, ticketDocumentId("random-secret-ticket"));
  assert.notEqual(first, "random-secret-ticket");
  assert.equal(first.length, 64);
});

test("guest scan copies avoid overwriting a destination scan with the same ID", () => {
  assert.equal(guestScanCopyId("guest-123", "scan-1", false), "scan-1");
  assert.equal(
    guestScanCopyId("guest-123", "scan-1", true),
    "guest_guest-123_scan-1",
  );
});

test("migration copy assigns the destination owner and keeps source provenance", () => {
  assert.deepEqual(
    guestScanDataForTarget(
      { barcode: "123", userId: "guest-123" },
      "account-456",
      "guest-123",
    ),
    {
      barcode: "123",
      userId: "account-456",
      migratedFromGuestUid: "guest-123",
    },
  );
});
