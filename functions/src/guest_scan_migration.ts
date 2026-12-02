import { createHash, randomBytes } from "node:crypto";
import {
  FieldPath,
  FieldValue,
  getFirestore,
  Timestamp,
} from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";

const ticketCollection = "_guest_scan_migrations";
const ticketLifetimeMs = 30 * 24 * 60 * 60 * 1000;
const pageSize = 100;

function requireAuthenticatedUid(
  auth: { uid: string } | undefined,
): string {
  if (!auth) {
    throw new HttpsError("unauthenticated", "Sign in before migrating scans.");
  }
  return auth.uid;
}

function requireTicket(value: unknown): string {
  if (typeof value !== "string" || !/^[A-Za-z0-9_-]{40,60}$/.test(value)) {
    throw new HttpsError("invalid-argument", "A valid migration ticket is required.");
  }
  return value;
}

export function ticketDocumentId(ticket: string): string {
  return createHash("sha256").update(ticket).digest("hex");
}

export function guestScanCopyId(
  sourceUid: string,
  scanId: string,
  targetDocumentExists: boolean,
): string {
  return targetDocumentExists ? `guest_${sourceUid}_${scanId}` : scanId;
}

export function guestScanDataForTarget(
  data: FirebaseFirestore.DocumentData,
  targetUid: string,
  sourceUid: string,
): FirebaseFirestore.DocumentData {
  return {
    ...data,
    userId: targetUid,
    migratedFromGuestUid: sourceUid,
  };
}

export const beginGuestScanMigration = onCall(
  { region: "us-central1" },
  async (request) => {
    const sourceUid = requireAuthenticatedUid(request.auth);
    if (request.auth?.token.firebase?.sign_in_provider !== "anonymous") {
      throw new HttpsError(
        "failed-precondition",
        "Only an anonymous guest account can start a scan migration.",
      );
    }

    const ticket = randomBytes(32).toString("base64url");
    const db = getFirestore();
    await db.collection(ticketCollection).doc(ticketDocumentId(ticket)).create({
      sourceUid,
      targetUid: null,
      cursor: null,
      state: "pending",
      createdAt: FieldValue.serverTimestamp(),
      expiresAt: Timestamp.fromMillis(Date.now() + ticketLifetimeMs),
    });

    return { ticket };
  },
);

export const migrateGuestScanBatch = onCall(
  { region: "us-central1" },
  async (request) => {
    const targetUid = requireAuthenticatedUid(request.auth);
    if (request.auth?.token.firebase?.sign_in_provider === "anonymous") {
      throw new HttpsError(
        "failed-precondition",
        "Sign in to the destination account before migrating scans.",
      );
    }

    const ticket = requireTicket(request.data?.ticket);
    const db = getFirestore();
    const ticketRef = db
      .collection(ticketCollection)
      .doc(ticketDocumentId(ticket));

    return db.runTransaction(async (transaction) => {
      const ticketSnapshot = await transaction.get(ticketRef);
      if (!ticketSnapshot.exists) {
        throw new HttpsError("not-found", "Migration ticket was not found.");
      }

      const ticketData = ticketSnapshot.data()!;
      const expiresAt = ticketData.expiresAt as Timestamp | undefined;
      if (!expiresAt || expiresAt.toMillis() <= Date.now()) {
        throw new HttpsError("deadline-exceeded", "Migration ticket expired.");
      }

      const claimedTargetUid = ticketData.targetUid as string | null;
      if (claimedTargetUid && claimedTargetUid !== targetUid) {
        throw new HttpsError(
          "permission-denied",
          "This migration belongs to a different destination account.",
        );
      }

      if (ticketData.state === "complete") {
        return { done: true, copied: 0 };
      }

      const sourceUid = ticketData.sourceUid as string;
      if (!sourceUid || sourceUid === targetUid) {
        throw new HttpsError("failed-precondition", "Invalid migration source.");
      }

      const sourceScans = db.collection("users").doc(sourceUid).collection("scans");
      let sourceQuery = sourceScans
        .orderBy(FieldPath.documentId())
        .limit(pageSize);
      const cursor = ticketData.cursor as string | null;
      if (cursor) {
        sourceQuery = sourceQuery.startAfter(cursor);
      }

      const sourceSnapshot = await transaction.get(sourceQuery);
      if (sourceSnapshot.empty) {
        transaction.update(ticketRef, {
          targetUid,
          state: "complete",
          completedAt: FieldValue.serverTimestamp(),
        });
        return { done: true, copied: 0 };
      }

      const targetScans = db.collection("users").doc(targetUid).collection("scans");
      const targetRefs = sourceSnapshot.docs.map((scan) =>
        targetScans.doc(scan.id),
      );
      const targetSnapshots = await Promise.all(
        targetRefs.map((reference) => transaction.get(reference)),
      );
      const copyRefs = sourceSnapshot.docs.map((scan, index) =>
        targetScans.doc(
          guestScanCopyId(sourceUid, scan.id, targetSnapshots[index].exists),
        ),
      );
      const alternateRefs = copyRefs.map((reference) =>
        transaction.get(reference),
      );
      const alternateSnapshots = await Promise.all(alternateRefs);

      let copied = 0;
      for (let index = 0; index < sourceSnapshot.docs.length; index++) {
        const source = sourceSnapshot.docs[index];
        const targetExists = targetSnapshots[index].exists;
        const copyRef = copyRefs[index];
        const copyExists = alternateSnapshots[index].exists;
        if (targetExists && !copyExists) {
          transaction.set(
            copyRef,
            guestScanDataForTarget(source.data(), targetUid, sourceUid),
          );
          copied++;
        } else if (!targetExists) {
          transaction.set(
            copyRef,
            guestScanDataForTarget(source.data(), targetUid, sourceUid),
          );
          copied++;
        }
      }

      transaction.update(ticketRef, {
        targetUid,
        state: "copying",
        cursor: sourceSnapshot.docs[sourceSnapshot.docs.length - 1].id,
        updatedAt: FieldValue.serverTimestamp(),
      });

      return { done: false, copied };
    });
  },
);
