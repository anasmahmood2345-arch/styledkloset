
const fs = require('fs');
const path = require('path');
const admin = require('firebase-admin');

const projectId = 'mysa-fashion-app';

const source = path.join(
  __dirname,
  '..',
  'outfitters_firestore_api.json'
);

const collectionName = 'products';

const READ_CHUNK_SIZE = 300;
const WRITE_BATCH_SIZE = 450;

// ---------------------------------------------
// 1. Check Firebase credentials
// ---------------------------------------------

if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
  console.error('Set GOOGLE_APPLICATION_CREDENTIALS first.');
  process.exit(1);
}

if (!fs.existsSync(process.env.GOOGLE_APPLICATION_CREDENTIALS)) {
  console.error('Firebase credentials file does not exist.');
  process.exit(1);
}

// ---------------------------------------------
// 2. Load product catalogue
// ---------------------------------------------

if (!fs.existsSync(source)) {
  console.error('Outfitters JSON file not found:', source);
  process.exit(1);
}

const products = JSON.parse(
  fs.readFileSync(source, 'utf8')
);

if (!Array.isArray(products) || products.length === 0) {
  console.error('Invalid or empty Outfitters product catalogue.');
  process.exit(1);
}

// ---------------------------------------------
// 3. Validate products
// ---------------------------------------------

const seenIds = new Set();
let missingImageCount = 0;

for (let index = 0; index < products.length; index++) {
  const product = products[index];
  const id = String(product.id || '').trim();

  if (!id || !id.startsWith('outfitters_')) {
    throw new Error(
      `Invalid Outfitters product ID at row ${index + 1}`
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
    typeof product.product_url !== 'string' ||
    !product.product_url.trim()
  ) {
    throw new Error(`Missing product URL: ${id}`);
  }

  // Missing images are allowed.
  // Flutter displays a neutral placeholder for these products.
  if (
    typeof product.image_url !== 'string' ||
    !product.image_url.trim()
  ) {
    missingImageCount++;
  }

  if (
    typeof product.price_pkr !== 'number' ||
    !Number.isFinite(product.price_pkr) ||
    product.price_pkr <= 0
  ) {
    throw new Error(`Invalid product price: ${id}`);
  }

  if (product.brand !== 'Outfitters') {
    throw new Error(`Incorrect brand: ${id}`);
  }
}

console.log(`Validated products: ${products.length}`);
console.log('Duplicate IDs: 0');
console.log(`Products without images: ${missingImageCount}`);

// ---------------------------------------------
// 4. Compare product data safely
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
// 5. Initialize Firebase Admin
// ---------------------------------------------

admin.initializeApp({
  credential: admin.credential.applicationDefault(),
  projectId,
});

const db = admin.firestore();

// Use REST transport instead of gRPC.
db.settings({ preferRest: true });

// ---------------------------------------------
// 6. Incremental Firestore synchronization
// ---------------------------------------------

async function main() {
  console.log('\n======================================');
  console.log('OUTFITTERS INCREMENTAL SYNCHRONIZATION');
  console.log('======================================');

  console.log(`Validated products: ${products.length}`);

  const productCollection = db.collection(collectionName);

  let newCount = 0;
  let updatedCount = 0;
  let unchangedCount = 0;
  let totalWrites = 0;
  let pendingWrites = 0;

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
      productCollection.doc(String(product.id).trim())
    );

    // Read existing documents in chunks.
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
      } else {
        const existingData = snapshot.data();

        if (hasChanges(existingData, product)) {
          batch.set(reference, product, { merge: true });

          updatedCount++;
          pendingWrites++;
          totalWrites++;
        } else {
          unchangedCount++;
        }
      }

      // Commit only when actual pending writes reach 450.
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

  console.log('\n======================================');
  console.log('OUTFITTERS SYNCHRONIZATION COMPLETED');
  console.log('======================================');

  console.log(`New products: ${newCount}`);
  console.log(`Updated products: ${updatedCount}`);
  console.log(`Unchanged products: ${unchangedCount}`);
  console.log(`Total Firestore writes: ${totalWrites}`);
  console.log(`Products without images: ${missingImageCount}`);

  console.log(`Project: ${projectId}`);
  console.log(`Collection: ${collectionName}`);
}

// ---------------------------------------------
// 7. Run synchronization
// ---------------------------------------------

main()
  .catch(error => {
    console.error('\nSYNCHRONIZATION FAILED:', error);
    process.exitCode = 1;
  })
  .finally(async () => {
    if (admin.apps.length > 0) {
      await admin.app().delete().catch(() => {});
    }
  });
