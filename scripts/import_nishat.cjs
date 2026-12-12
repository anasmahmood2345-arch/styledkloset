
const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

const PROJECT_ID = 'mysa-fashion-app';
const COLLECTION_NAME = 'products';

const READ_CHUNK_SIZE = 300;
const WRITE_BATCH_SIZE = 450;

const DATA_FILE = path.resolve(
  __dirname,
  '../product_sync/data/nishat_firestore.json'
);

// ---------------------------------------------
// 1. Stable comparison of product data
// ---------------------------------------------

function stableStringify(value) {
  if (value === null || typeof value !== 'object') {
    return JSON.stringify(value);
  }

  if (Array.isArray(value)) {
    return `[${value.map(stableStringify).join(',')}]`;
  }

  const keys = Object.keys(value).sort();

  return `{${keys.map(key =>
    `${JSON.stringify(key)}:${stableStringify(value[key])}`
  ).join(',')}}`;
}

function hasChanges(existing, incoming) {
  return Object.keys(incoming).some(key =>
    stableStringify(existing[key]) !== stableStringify(incoming[key])
  );
}

// ---------------------------------------------
// 2. Incremental Nishat synchronization
// ---------------------------------------------

async function importNishat() {
  console.log('\n======================================');
  console.log('NISHAT LINEN INCREMENTAL SYNCHRONIZATION');
  console.log('======================================');

  // Check credentials.
  const credentialsPath = process.env.GOOGLE_APPLICATION_CREDENTIALS;

  if (!credentialsPath) {
    throw new Error(
      'Set GOOGLE_APPLICATION_CREDENTIALS first.'
    );
  }

  if (!fs.existsSync(credentialsPath)) {
    throw new Error(
      'Firebase credentials file does not exist.'
    );
  }

  // Check source data.
  if (!fs.existsSync(DATA_FILE)) {
    throw new Error(`Data file not found: ${DATA_FILE}`);
  }

  const products = JSON.parse(
    fs.readFileSync(DATA_FILE, 'utf8')
  );

  if (!Array.isArray(products) || products.length === 0) {
    throw new Error('Product data is empty or invalid.');
  }

  // -------------------------------------------
  // 3. Validate all products before Firebase
  // -------------------------------------------

  const seenIds = new Set();

  for (const product of products) {
    const id = String(product.id || '').trim();

    if (!id || !id.startsWith('nishat_')) {
      throw new Error(`Invalid Nishat product ID: ${id}`);
    }

    if (!product.name || !product.product_url) {
      throw new Error(`Missing essential product data: ${id}`);
    }

    if (seenIds.has(id)) {
      throw new Error(`Duplicate product ID: ${id}`);
    }

    seenIds.add(id);
  }

  console.log(`Validated products: ${products.length}`);

  // -------------------------------------------
  // 4. Initialize Firebase Admin
  // -------------------------------------------

  admin.initializeApp({
    credential: admin.credential.applicationDefault(),
    projectId: PROJECT_ID,
  });

  const db = admin.firestore();

  // Use REST transport.
  db.settings({ preferRest: true });

  const collection = db.collection(COLLECTION_NAME);

  // -------------------------------------------
  // 5. Synchronization counters
  // -------------------------------------------

  let newCount = 0;
  let updatedCount = 0;
  let unchangedCount = 0;

  let pendingWrites = 0;
  let totalWrites = 0;

  let batch = db.batch();

  async function commitBatch() {
    if (pendingWrites === 0) {
      return;
    }

    await batch.commit();

    console.log(
      `Firestore writes completed: ${totalWrites}`
    );

    batch = db.batch();
    pendingWrites = 0;
  }

  // -------------------------------------------
  // 6. Read, compare and update products
  // -------------------------------------------

  for (
    let start = 0;
    start < products.length;
    start += READ_CHUNK_SIZE
  ) {
    const chunk = products.slice(
      start,
      start + READ_CHUNK_SIZE
    );

    const references = chunk.map(product =>
      collection.doc(String(product.id).trim())
    );

    const snapshots = await db.getAll(...references);

    for (let i = 0; i < chunk.length; i++) {
      const product = chunk[i];
      const reference = references[i];
      const snapshot = snapshots[i];

      if (!snapshot.exists) {
        batch.set(reference, product, { merge: true });

        newCount++;
        pendingWrites++;
        totalWrites++;
      } else if (hasChanges(snapshot.data(), product)) {
        batch.set(reference, product, { merge: true });

        updatedCount++;
        pendingWrites++;
        totalWrites++;
      } else {
        unchangedCount++;
      }

      // Commit only actual pending writes.
      if (pendingWrites >= WRITE_BATCH_SIZE) {
        await commitBatch();
      }
    }

    console.log(
      `Checked ${Math.min(start + chunk.length, products.length)}/${products.length}`
    );
  }

  // Commit remaining writes.
  await commitBatch();

  // -------------------------------------------
  // 7. Final report
  // -------------------------------------------

  console.log('\n======================================');
  console.log('NISHAT LINEN SYNCHRONIZATION COMPLETED');
  console.log('======================================');

  console.log(`New products: ${newCount}`);
  console.log(`Updated products: ${updatedCount}`);
  console.log(`Unchanged products: ${unchangedCount}`);
  console.log(`Total Firestore writes: ${totalWrites}`);

  console.log(`Project: ${PROJECT_ID}`);
  console.log(`Collection: ${COLLECTION_NAME}`);
}

// ---------------------------------------------
// 8. Execute and handle errors
// ---------------------------------------------

importNishat()
  .catch(error => {
    console.error('\nNISHAT SYNCHRONIZATION FAILED:');
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    if (admin.apps.length > 0) {
      await admin.app().delete().catch(() => {});
    }
  });
