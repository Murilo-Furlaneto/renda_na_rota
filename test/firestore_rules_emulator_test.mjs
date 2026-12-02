import assert from 'node:assert/strict';

const projectId = process.env.GCLOUD_PROJECT ?? 'demo-renda-na-rota';
const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST ?? '127.0.0.1:9099';
const firestoreHost = process.env.FIRESTORE_EMULATOR_HOST ?? '127.0.0.1:8080';
const authUrl = `http://${authHost}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=fake-api-key`;
const firestoreUrl = `http://${firestoreHost}/v1/projects/${projectId}/databases/(default)/documents`;

async function createUser(label) {
  const response = await fetch(authUrl, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      email: `${label}-${Date.now()}@example.test`,
      password: 'Emulator-only-password-123',
      returnSecureToken: true,
    }),
  });
  const body = await response.json();
  assert.equal(response.status, 200, JSON.stringify(body));
  return body;
}

async function expectStatus(response, status) {
  const body = await response.text();
  assert.equal(response.status, status, body);
}

const owner = await createUser('owner');
const otherUser = await createUser('other');
const documentId = `activity-${Date.now()}`;
const ownerDocument =
  `${firestoreUrl}/users/${owner.localId}/activities/${documentId}`;
const collectionUrl =
  `${firestoreUrl}/users/${owner.localId}/activities?documentId=${documentId}`;
const activity = {
  fields: {
    title: { stringValue: 'Emulator rule test' },
    amountCents: { integerValue: '1200' },
  },
};

await expectStatus(
  await fetch(collectionUrl, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${owner.idToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(activity),
  }),
  200,
);

await expectStatus(
  await fetch(ownerDocument, {
    headers: { Authorization: `Bearer ${owner.idToken}` },
  }),
  200,
);

await expectStatus(
  await fetch(ownerDocument, {
    headers: { Authorization: `Bearer ${otherUser.idToken}` },
  }),
  403,
);

await expectStatus(await fetch(ownerDocument), 403);

await expectStatus(
  await fetch(collectionUrl, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${otherUser.idToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(activity),
  }),
  403,
);

const ownedPaths = [
  `users/${owner.localId}/goals/daily`,
  `users/${owner.localId}/platforms/private-platform`,
  `users/${owner.localId}/expenseCategories/private-category`,
  `users/${owner.localId}/vehicles/car-1`,
  `users/${owner.localId}/recurringExpenses/bill-1`,
  `users/${owner.localId}/recurringExpenses/bill-1/occurrences/2026-12-02`,
];

for (const path of ownedPaths) {
  const document = `${firestoreUrl}/${path}`;
  await expectStatus(
    await fetch(document, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${owner.idToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(activity),
    }),
    200,
  );
  await expectStatus(
    await fetch(document, {
      headers: { Authorization: `Bearer ${owner.idToken}` },
    }),
    200,
  );
  await expectStatus(
    await fetch(document, {
      headers: { Authorization: `Bearer ${otherUser.idToken}` },
    }),
    403,
  );
  await expectStatus(await fetch(document), 403);
}

for (const path of ownedPaths) {
  const foreignDocument = documentUrl(path, otherUser.localId);
  await expectStatus(
    await fetch(foreignDocument, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${owner.idToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(activity),
    }),
    403,
  );
}

console.log('Firestore security rule emulator tests passed.');

function documentUrl(path, uid) {
  return `${firestoreUrl}/${path.replace(`users/${owner.localId}`, `users/${uid}`)}`;
}
