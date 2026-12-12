// One-time dataset importer for MYSA.
// Requires a Firebase service-account JSON file with Firestore permissions.
// Run from this folder after setting GOOGLE_APPLICATION_CREDENTIALS.
const fs = require('fs');
const path = require('path');
const admin = require('firebase-admin');

const projectId = 'mysa-fashion-app';
const source = path.join(__dirname, '..', 'data', 'products.json');
if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
  console.error('Set GOOGLE_APPLICATION_CREDENTIALS to your Firebase service-account JSON path.');
  process.exit(1);
}
const products = JSON.parse(fs.readFileSync(source, 'utf8'));
admin.initializeApp({
  credential: admin.credential.applicationDefault(),
  projectId,
});
const db = admin.firestore();

async function main() {
  let batch = db.batch();
  let count = 0;
  let committed = 0;
  for (const product of products) {
    const id = String(product.id || '').trim();
    if (!id) continue;
    batch.set(db.collection('products').doc(id), product, { merge: true });
    count++;
    if (count % 450 === 0) {
      await batch.commit();
      committed += 450;
      console.log(`Imported ${committed}/${products.length}`);
      batch = db.batch();
    }
  }
  if (count % 450 !== 0) await batch.commit();
  console.log(`Done. Imported ${count} products into ${projectId}/products.`);
  await admin.app().delete();
}
main().catch(async error => {
  console.error(error);
  await admin.app().delete().catch(() => {});
  process.exit(1);
});
