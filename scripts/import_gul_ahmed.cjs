
const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

const PROJECT_ID = 'mysa-fashion-app';
const COLLECTION_NAME = 'products';

const READ_CHUNK_SIZE = 300;
const WRITE_BATCH_SIZE = 450;

const DATA_FILE = path.join(
  __dirname,
  '..',
  'product_sync',
  'data',
  'gul_ahmed_firestore.json'
);

// ---------------------------------------------
// 1. Stable comparison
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
// 2. Incremental Gul Ahmed synchronization
// ---------------------------------------------

async function importGulAhmed() {
  console.log('\n======================================');
  console.log('GUL AHMED INCREMENTAL SYNCHRONIZATION');
  console.log('======================================');

  // Check Firebase credentials.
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

  // Check dataset.
  if (!fs.existsSync(DATA_FILE)) {
    throw new Error(`Dataset not found: ${DATA_FILE}`);
  }

  const dataset = JSON.parse(
    fs.readFileSync(DATA_FILE, 'utf8')
  );

  const products = dataset.products;

  if (!Array.isArray(products) || products.length === 0) {
    throw new Error('No products found in the dataset.');
  }

  if (dataset.brand !== 'Gul Ahmed') {
    throw new Error('Dataset brand validation failed.');
  }

  if (dataset.total_products !== products.length) {
    throw new Error('Dataset product count does not match.');
  }

  // -------------------------------------------
  // 3. Validate every product
  // -------------------------------------------

  const seenIds = new Set();

  for (let index = 0; index < products.length; index++) {
    const product = products[index];
    const id = String(product.id || '').trim();

    if (!id || !id.startsWith('gul_ahmed_')) {
      throw new Error(
        `Invalid Gul Ahmed product ID at row ${index + 1}`
      );
    }

    if (seenIds.has(id)) {
      throw new Error(`Duplicate product ID: ${id}`);
    }

    seenIds.add(id);

    if (
      typeof product.name !== 'string' ||
      !product.name.trim()
    ) {
      throw new Error(`Missing product name: ${id}`);
    }

    if (
      typeof product.image_url !== 'string' ||
      !product.image_url.trim()
    ) {
      throw new Error(`Missing product image: ${id}`);
    }

    if (
      typeof product.product_url !== 'string' ||
      !product.product_url.trim()
    ) {
      throw new Error(`Missing product URL: ${id}`);
    }

    if (
      typeof product.price_pkr !== 'number' ||
      !Number.isFinite(product.price_pkr) ||
      product.price_pkr <= 0
    ) {
      throw new Error(`Invalid product price: ${id}`);
    }

    if (product.brand !== 'Gul Ahmed') {
      throw new Error(`Incorrect brand: ${id}`);
    }
  }

  console.log(`Validated products: ${products.length}`);
  console.log('Duplicate IDs: 0');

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
  // 5. Counters and batch management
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
  // 6. Read, compare and synchronize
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
  console.log('GUL AHMED SYNCHRONIZATION COMPLETED');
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

importGulAhmed()
  .catch(error => {
    console.error('\nGUL AHMED SYNCHRONIZATION FAILED:');
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    if (admin.apps.length > 0) {
      await admin.app().delete().catch(() => {});
    }
  });
