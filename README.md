# Snake Android App

Open this project in Android Studio to build and publish to Google Play.

## Build and run
1. Open `SnakeAndroidApp` in Android Studio.
2. Let Gradle sync.
3. Run on device/emulator.

## Update app for Play Store
1. Edit game file: `app/src/main/assets/index.html`.
2. In `app/build.gradle.kts`, increase:
   - `versionCode` (must always go up)
   - `versionName` (user visible)
3. Build signed bundle:
   - Build > Generate Signed Bundle / APK > Android App Bundle
4. Upload `.aab` to Google Play Console as a new release.

## Important
- Keep the same package name (`applicationId`) after first publish.
- Use the same signing key for every update.
