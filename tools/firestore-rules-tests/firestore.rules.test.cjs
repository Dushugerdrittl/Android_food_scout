const fs = require('node:fs');
const path = require('node:path');
const { after, before, beforeEach, test } = require('node:test');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const { deleteDoc, doc, getDoc, setDoc } = require('firebase/firestore');

const projectId = 'demo-food-scout';
let testEnvironment;

before(async () => {
  const rules = fs.readFileSync(
    path.join(__dirname, '..', '..', 'firestore.rules'),
    'utf8',
  );
  testEnvironment = await initializeTestEnvironment({
    projectId,
    firestore: { rules },
  });
});

after(async () => {
  await testEnvironment.cleanup();
});

beforeEach(async () => {
  await testEnvironment.clearFirestore();
});

test('scan and choice records are restricted to their owning account', async () => {
  const ownerDb = testEnvironment.authenticatedContext('owner').firestore();
  const otherDb = testEnvironment.authenticatedContext('other').firestore();
  const scanPath = 'users/owner/scans/scan-1';
  const choicePath = 'users/owner/choices/choice-1';

  await assertSucceeds(setDoc(doc(ownerDb, scanPath), { barcode: '123' }));
  await assertSucceeds(setDoc(doc(ownerDb, choicePath), { choice: 'save' }));
  await assertSucceeds(getDoc(doc(ownerDb, scanPath)));
  await assertFails(getDoc(doc(otherDb, scanPath)));
  await assertFails(setDoc(doc(otherDb, scanPath), { barcode: '456' }));
  await assertFails(getDoc(doc(otherDb, choicePath)));
});

test('settings are readable and writable only by their owner', async () => {
  const ownerDb = testEnvironment.authenticatedContext('owner').firestore();
  const otherDb = testEnvironment.authenticatedContext('other').firestore();
  const settingsPath = 'users/owner/settings/app';

  await assertSucceeds(setDoc(doc(ownerDb, settingsPath), { theme: 'dark' }));
  await assertSucceeds(getDoc(doc(ownerDb, settingsPath)));
  await assertFails(getDoc(doc(otherDb, settingsPath)));
  await assertFails(
    setDoc(doc(otherDb, settingsPath), { theme: 'light' }),
  );
});

test('product documents are public read-only', async () => {
  await testEnvironment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), 'products/123'), { name: 'Food' });
  });

  const publicDb = testEnvironment.unauthenticatedContext().firestore();
  const signedInDb = testEnvironment.authenticatedContext('owner').firestore();
  const product = doc(publicDb, 'products/123');

  await assertSucceeds(getDoc(product));
  await assertFails(setDoc(doc(signedInDb, 'products/123'), { name: 'Edit' }));
  await assertFails(deleteDoc(product));
});

test('guest device records remain owned by the account UID', async () => {
  const ownerDb = testEnvironment.authenticatedContext('owner').firestore();
  const otherDb = testEnvironment.authenticatedContext('other').firestore();
  const devicePath = 'guest_devices/device-1';

  await assertSucceeds(
    setDoc(doc(ownerDb, devicePath), { ownerUid: 'owner' }),
  );
  await assertSucceeds(getDoc(doc(ownerDb, devicePath)));
  await assertFails(getDoc(doc(otherDb, devicePath)));
  await assertFails(
    setDoc(doc(otherDb, devicePath), { ownerUid: 'other' }),
  );
});
