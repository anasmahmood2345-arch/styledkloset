# Mysa UI Refresh

This refresh is based on the existing Mysa Flutter project. It keeps the Firebase Authentication and Firestore profile flow in place.

## Visual updates
- Refined app-wide colours, typography, form fields, buttons, and card styling.
- Added a custom rounded bottom navigation bar with animated selected states.
- Redesigned outfit cards with category, occasion, palette, and bookmark details.
- Improved Explore and Saved layouts, search feedback, empty states, and responsive grids for mobile/tablet/desktop widths.
- Refreshed sign-in and sign-up introductory panels.
- Added responsive grid sizing on Home, Explore, and Saved screens.
- Cleaned up the profile editor chip-selection callback to remove the two analyzer style notices.

## Run locally
From the `ai_tryon_app` project folder:

```powershell
flutter pub get
flutter analyze
flutter run -d chrome
```

The app uses the same Firebase configuration as the project it was based on. No new Firebase project or database is required. Keep your original project folder as a backup until you have tested this version.

Note: This environment does not have the Flutter SDK installed, so the project could not be launched or analyzed here. Please run the commands above on your development machine and share any errors if they appear.
