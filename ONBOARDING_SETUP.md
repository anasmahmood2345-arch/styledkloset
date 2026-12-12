# MYSA first-login setup

## What changed

Verified users who have not finished setup see separate pages in this order:
1. Gender (Female, Male, Other, Prefer not to say).
2. Tops and bottoms sizes (XS–8XL, or Not sure), plus optional height in cm.
3. Occupation: select an option or enter it manually.
4. City and country, with a Skip location option.
5. Age range, including Prefer not to say.
6. Body type, including Not sure and Prefer not to say.
7. Favourite colours (multiple selections or No preference).
8. Aesthetics / clothing styles (multiple selections or No preference).
9. Occasions (multiple selections or No preference).
10. Preferred fit and fabrics (multiple fabrics or No preference).
11. Clean your camera lens (WhatsApp reference image).
12. Remove glasses and hair accessories (WhatsApp reference image).
13. Use natural light (WhatsApp reference image).
14. Keep a neutral expression (WhatsApp reference image).
15. Preview and optionally upload a full-body JPEG/PNG, maximum 5 MB.

The four photo-guide images are cropped from the supplied WhatsApp screenshots.
They are reference illustrations, not a user's uploaded photo. Questions and
options from the other screenshots are implemented as real controls, rather
than embedding screenshots of forms. Photo selection uses the system file
picker; there is no direct camera capture or AI body analysis.

Drafts are stored under users/{uid}.onboarding, with onboardingStep saved after
each successful Continue. Changes on the current page are committed when
Continue is pressed. Completion is stored only after Finish setup succeeds.
Later logins read onboardingCompleted and go directly to Home. Existing accounts
without this flag will complete setup once too. Signing out uses the existing
Firebase authentication flow. Email verification remains required.

## Run on your computer

Use a Flutter SDK whose bundled Dart satisfies the existing ^3.13.5 requirement.
The SDK constraint and original Firebase options were preserved.

From the ai_tryon_app folder:

```powershell
flutter --version
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

Two dependencies were added: file_selector and firebase_storage. The provided
pubspec.lock is the original lock; flutter pub get must resolve the new packages.
macOS sandbox entitlements now permit user-selected read-only files and outgoing
network requests. Existing source folders and Firebase project IDs are retained.
The duplicate theme arguments, missing saved icon and unnecessary underscores
reported earlier are also fixed.

## Firebase console setup (required for uploads)

Open the existing mysa-fashion-app project in Firebase Console. Enable Cloud
Storage and ensure the configured bucket exists. Review the plan/setup required
by the console. No cloud settings or rules were deployed by this code change.

Merge the owner-only path rule in storage.rules.example into your existing
Storage rules and publish it. Do not replace unrelated production rules. The
file limits upload size to 5 MB and restricts reads/writes to the verified owner.

Firestore must allow the signed-in user to read/write their own users/{uid}
document. firestore.rules.example shows the minimum owner rule; merge with
existing rules as needed. These .example files are documentation and are not
automatically deployed by firebase.json.

The image is stored at users/{uid}/onboarding/full_body.jpg (or .png) in Storage.
Firestore stores fullBodyPhotoPath; no public download URL is created. Choosing
an image only previews it. Finish setup uploads it. Finish without a photo saves
completion without uploading the selected image. If the first-login upload fails or takes over 20 seconds, setup continues
without a photo: details and completion are saved, then Home opens. A message
explains that the photo can be added later from Profile. If the final Firestore write fails after an
upload, that private object can remain in Storage; retry reuses the uploaded
path in the current session. No photo processing is performed.

## Validation and manual checks

Flutter/Dart are unavailable in the editing environment. Compilation, package
resolution, Flutter tests and live Firebase operations have NOT been run here.
Asset decoding, YAML/plist validity, archive integrity and integration source
checks were performed locally.

After running the commands above, verify:
- A newly verified account opens the department page, not Home.
- Empty required answers show validation and remain on the page.
- Sizes, job, city, age and body type can be selected/entered; Back keeps values.
- Skip location works; setup never requests location permission.
- Closing and logging in before completion resumes the last saved page.
- The four guide images appear in the specified order.
- Canceling the photo picker retains the current page; invalid/large images fail.
- A selected image previews correctly and can be removed or replaced.
- Finish without a photo succeeds even if Storage is not configured.
- Upload completion writes the private photo path and completion flag.
- Denied Storage access still saves details and opens Home without a photo.
- Denied Firestore access shows a save error and does not mark completion.
- Subsequent login goes directly to Home, including on a different device.
- A second account receives its own independent setup.
- Sign-out, email verification and the original Home/Profile/Saved flows work.


## Profile details update

Profile > View & edit all profile details opens a live account details page.
The Edit my profile button opens the same page. Department, tops/bottoms,
occupation, city/country, age range and body type each open a separate editor
pre-filled with the saved answers. Save changes writes only that section to both
onboarding and stylePreferences in the same Firestore write. It does not change
onboardingCompleted or onboardingStep. Closing an editor without saving discards
changes. The existing name, measurements, colours and style editor is accessible
from the button at the bottom. Clothing-size changes there also update topSize.

The details page reads the private full-body photo using authenticated Storage
access. Its photo editor can replace the image or save without a photo. Removing
a photo from the profile clears its Firestore reference; it does not delete the
old Storage object. No automatic Storage deletion has been added.

Check additionally after running flutter analyze and flutter test:
- Finish first-login setup, open Profile and verify every answer is displayed.
- Open each Edit page; verify saved values are pre-filled.
- Save one section, relaunch and verify the change persists on the same account.
- Verify other sections, colours, fabrics and style preferences remain intact.
- Close an editor without saving; verify the previous value remains.
- Change top size in either editor and verify both profile summaries agree.
- View, replace and remove the optional photo; verify failed saves stay on page.
- Confirm subsequent logins still open Home and never restart onboarding.

UI tests for edit-mode pre-filling and Save changes were added. They have not
been executed here because Flutter/Dart are not installed in this environment.

All 24 Dart source/test files also passed Tree-sitter Dart grammar parsing. This does not substitute for flutter analyze or runtime testing.


## Final-page behavior
Finish setup saves details and goes straight to Home with or without a photo.
Finish without a photo does the same without attempting an upload. If an optional
first-login upload fails or times out after 20 seconds, it is canceled where
possible; the app saves details without a photo and opens Home. A failed details
write still shows a retry error, because the app must not claim unsaved data was
saved. Profile photo-edit failures continue to show an error so existing photos
are not silently discarded. No extra server reload is required after a successful
completion write; subsequent logins still read the stored completion flag.


## Style snapshot questions

First-login setup now has 15 pages. The new style questions use the exact
stylePreferences keys already read by the Profile snapshot and style editor:
heightCm, preferredColors, clothingStyles, preferredOccasions, preferredFit and
preferredFabrics. Height is optional and validates 80–250 cm if entered. New
selection pages require a selection and offer No preference. Selecting No
preference clears other selections in that group, and choosing a specific
option removes No preference. Colour updates remove overlaps in avoidedColors.

The details hub includes separate Edit actions for these new style sections.
Existing completed accounts are not forced to repeat setup. Old unfinished
accounts that had reached the photo guide are resumed at the first new style
question; other answers remain saved. New drafts store onboardingFlowVersion 2.

Additional manual checks: complete all new selection pages, finish with no
photo, verify all five Style Snapshot cards show saved details, edit each new
section, and confirm the values survive a fresh login. UI tests for multiple
colour selection, exclusive No preference, and migration of an unfinished old
draft were added but cannot run here without Flutter.


## Gender and size wording update
Page 1 is now Select your gender; page 2 is Select your preferred size.
Gender saves as gender in onboarding and stylePreferences and is shown in
Profile > Gender. Existing department values are preserved as historical data
but are not treated as gender. An unfinished old draft without gender resumes
on page 1 so the user can explicitly answer; other saved answers are retained.
Completed accounts can add their gender in Profile without repeating setup.
Tops and bottoms remain separate size choices, and optional height is retained.
