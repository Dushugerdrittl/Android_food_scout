import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import test from "node:test";

import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";

const projectId = process.env.GCLOUD_PROJECT ?? "demo-food-scout";
const functionsEmulatorAvailable =
  process.env.FIRESTORE_EMULATOR_HOST !== undefined;
const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST ?? "127.0.0.1:9099";
const functionsHost = "127.0.0.1:5001";

async function createAuthUser({
  email,
  password,
}: {
  email?: string;
  password?: string;
} = {}): Promise<{ uid: string; idToken: string }> {
  const response = await fetch(
    `http://${authHost}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=fake-api-key`,
    {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({
        ...(email ? { email, password } : {}),
        returnSecureToken: true,
      }),
    },
  );
  const data = (await response.json()) as {
    localId?: string;
    idToken?: string;
    error?: { message?: string };
  };
  assert.equal(response.ok, true, data.error?.message);
  assert.ok(data.localId);
  assert.ok(data.idToken);
  return { uid: data.localId, idToken: data.idToken };
}

async function callFunction(
  name: string,
  idToken: string,
  data: Record<string, unknown> = {},
): Promise<{ response: Response; body: Record<string, unknown> }> {
  const response = await fetch(
    `http://${functionsHost}/${projectId}/us-central1/${name}`,
    {
      method: "POST",
      headers: {
        authorization: `Bearer ${idToken}`,
        "content-type": "application/json",
      },
      body: JSON.stringify({ data }),
    },
  );
  return {
    response,
    body: (await response.json()) as Record<string, unknown>,
  };
}

test(
  "migration requires its guest ticket, binds one destination, and resumes batches",
  { skip: !functionsEmulatorAvailable },
  async () => {
    initializeApp({ projectId });
    const db = getFirestore();
    const guest = await createAuthUser();
    const target = await createAuthUser({
      email: `target-${randomUUID()}@example.test`,
      password: "test-password-123",
    });
    const otherTarget = await createAuthUser({
      email: `other-${randomUUID()}@example.test`,
      password: "test-password-456",
    });

    const sourceScans = db
      .collection("users")
      .doc(guest.uid)
      .collection("scans");
    const targetScans = db
      .collection("users")
      .doc(target.uid)
      .collection("scans");
    const batch = db.batch();
    for (let index = 0; index < 102; index++) {
      const scanId = `scan-${index.toString().padStart(3, "0")}`;
      batch.set(sourceScans.doc(scanId), {
        userId: guest.uid,
        barcode: `barcode-${index}`,
        productName: `Guest scan ${index}`,
      });
    }
    batch.set(targetScans.doc("scan-000"), {
      userId: target.uid,
      barcode: "pre-existing",
      productName: "Keep existing destination scan",
    });
    await batch.commit();

    const begin = await callFunction(
      "beginGuestScanMigration",
      guest.idToken,
    );
    assert.equal(begin.response.ok, true);
    const ticket = (begin.body.result as { ticket?: unknown } | undefined)
      ?.ticket;
    assert.equal(typeof ticket, "string");

    const firstBatch = await callFunction(
      "migrateGuestScanBatch",
      target.idToken,
      { ticket },
    );
    assert.equal(firstBatch.response.ok, true);
    assert.deepEqual(firstBatch.body.result, { done: false, copied: 100 });

    const wrongTarget = await callFunction(
      "migrateGuestScanBatch",
      otherTarget.idToken,
      { ticket },
    );
    assert.equal(
      (wrongTarget.body.error as { status?: string } | undefined)?.status,
      "PERMISSION_DENIED",
    );

    const secondBatch = await callFunction(
      "migrateGuestScanBatch",
      target.idToken,
      { ticket },
    );
    assert.equal(secondBatch.response.ok, true);
    assert.deepEqual(secondBatch.body.result, { done: false, copied: 2 });

    const complete = await callFunction(
      "migrateGuestScanBatch",
      target.idToken,
      { ticket },
    );
    assert.equal(complete.response.ok, true);
    assert.deepEqual(complete.body.result, { done: true, copied: 0 });

    const existing = await targetScans.doc("scan-000").get();
    assert.equal(
      existing.data()?.productName,
      "Keep existing destination scan",
    );
    const collisionCopy = await targetScans
      .doc(`guest_${guest.uid}_scan-000`)
      .get();
    assert.equal(collisionCopy.data()?.userId, target.uid);
    assert.equal(collisionCopy.data()?.migratedFromGuestUid, guest.uid);

    const guestScanAfter = await sourceScans.doc("scan-000").get();
    assert.equal(guestScanAfter.exists, true);
    const destinationCount = await targetScans.count().get();
    assert.equal(destinationCount.data().count, 103);
  },
);
