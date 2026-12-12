# Mysa — Personal Style & Virtual Try-On App

Mysa is a Flutter application prototype for a personal outfit discovery experience. It includes Firebase email/password authentication, email verification, Home / Explore / Saved / Profile screens, and an editable personal style profile.

## Run the project

1. Install Flutter and set it up for your target platform.
2. Open this project folder in VS Code.
3. In the VS Code terminal, run:

   ```bash
   flutter pub get
   flutter run -d chrome
   ```

   For an Android device or emulator, run `flutter run` after confirming `flutter doctor` is ready for Android.

## Firebase setup

The project uses Firebase Authentication and Cloud Firestore. The `lib/firebase_options.dart` file is generated Firebase configuration for the Firebase project already associated with this code. If you are moving the project to a different Firebase project, rerun FlutterFire configuration and replace the configuration files as appropriate.

Enable **Email/Password** under Firebase Authentication. Create a Cloud Firestore database. The profile feature stores the signed-in user's profile at `users/{uid}`.

Example Firestore rules for user-owned profiles:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, create, update, delete:
        if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

Publish the rules in Firebase Console → Firestore Database → Rules. Do not use open rules that allow every user to read or edit every profile.

## Editable profile

From **Profile → Edit my profile**, users can update:

- Display name, optional height in centimetres and usual clothing size
- Preferred and avoided colours
- Clothing styles (including Pakistani/South Asian, Western, modest, fusion, traditional, minimal and other styles)
- Preferred fit, style mood and coverage preference
- Preferred fabrics and occasions
- Optional budget and additional style notes

The app saves preferences in the signed-in user's own `users/{uid}` document under `stylePreferences`. The profile screen reads the document from Firestore and displays a style snapshot and completion indicator. The existing email verification, login and logout flow has been retained.

## Current prototype limitations

Outfit cards still use the project's sample outfit data. Saving an outfit currently lasts only while the app session is running. AI-generated try-on, live weather integration, recommendation logic using these profile preferences, and shopping links need to be connected as separate implementation steps; the editable profile alone does not make those features AI-powered.


## MYSA product catalogue (3,228 dataset products)

Home and Explore now read the `products` collection in Cloud Firestore. Each product document uses the original dataset `id` as its Firestore document ID and retains all 20 dataset fields, including `brand`, `name`, `category`, `gender`, `price_pkr`, `colors`, `sizes`, `image_url`, `product_url`, `fabric`, `style`, `occasion`, `season`, `pattern`, and `fit`.

### Import the Excel dataset into Firestore

The Excel dataset was converted without dropping its product fields to `data/products.json` (3,228 records). To upload it to the Firebase project configured in `lib/firebase_options.dart`:

1. In Firebase Console for **mysa-fashion-app**, make sure Cloud Firestore is created and Authentication (Email/Password) is enabled as before.
2. Open Project settings → Service accounts → Generate new private key. Keep the downloaded key private; do not upload it to GitHub or share it.
3. Put the key somewhere safe on your computer, outside the project folder.
4. Open a terminal in `scripts` and run `npm install`.
5. Set the environment variable to the full path of the downloaded key:
   - PowerShell: `$env:GOOGLE_APPLICATION_CREDENTIALS="C:\path\to\your-service-account.json"`
   - Command Prompt: `set GOOGLE_APPLICATION_CREDENTIALS=C:\path\to\your-service-account.json`
6. Run `npm run import` from the `scripts` folder. The script imports in batches below Firestore's 500-write batch limit and reports progress.
7. Publish the provided `firestore.rules.example` contents in Firebase Console → Firestore Database → Rules. These rules allow signed-in users to read products and prevent client-side catalogue writes.

The Admin SDK importer is intentionally not run from the Flutter app: a service-account private key must never be embedded in a mobile/web app. I cannot directly write to your Firebase project from this workspace because its private Admin credentials are not part of the uploaded project.

### Catalogue experience

- Home shows the Firestore products and category chips.
- Explore shows Firestore products with text search, category filtering, and Women/Men filtering.
- Tapping a product opens its details, including the dataset image, PKR price, sizes, colors, fabric, and other available attributes.
- **View Original Product** opens the exact `product_url` from the dataset.
- Existing Firebase Authentication and app navigation are retained.
