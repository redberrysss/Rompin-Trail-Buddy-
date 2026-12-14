# Rompin Forest Explorer — Flutter

Malay-first Android/iOS nature exploration app for participants and facilitators. The app uses Flutter, Provider/ChangeNotifier, Firebase Authentication/Firestore/Storage, and Hive. It supports guided nature walks, sensory stations with audio, treasure hunts, nature collage/physical craft, discovery history, progress, groups, and facilitator reports.

## Run and verify

Use a current Flutter SDK compatible with the lockfile. This work is being verified with Flutter 3.47.9 / Dart 3.13.7, JDK 17+, Gradle 8.14.3, AGP 8.13.0, and Kotlin 2.2.20. iOS minimum: 15.5. Android and iOS are the configured app targets; web/desktop recognition is not supported by the ML Kit plugin.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release
flutter build ios --release --no-codesign
```

Firebase client configuration is expected at `android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist`. Both were present during inspection. These client configuration files are not server credentials. Never add service-account JSON or private signing keys.

## Camera AI

Open **Teroka → Buka Kamera**, then take a photograph or choose **Galeri**. Images are validated and processed by the bundled ML Kit base image-labeling model using `google_mlkit_image_labeling`. No recognition API key, paid endpoint, Roboflow account, or separately downloaded model asset is required. Inference runs on the device, without an application image upload. The original Roboflow service name remains only as a compatibility adapter.

Supported suggestions are mapped conservatively to the existing categories **Pokok, Bunga, Serangga, Burung**. Other objects remain available through manual entry under **Lain-lain**. Scores below 75% are shown as uncertain and do not prefill a confirmed name. No relevant label produces a clear no-result state. All suggestions require human review. Scores are model confidence scores, not measured accuracy. This is not a species classifier or a plant safety tool.

The confirmation screen previews the image, shows confidence, permits corrections, and offers reanalysis or retake. Camera denial offers gallery and settings recovery. Android lost picker results are checked when reopening the capture screen. The native image picker owns and releases camera resources. Each inference creates and closes its ML Kit labeler, including failure and timeout paths.

Only after confirmation does the existing Explore workflow upload to `users/<uid>/activity_1/<id>.jpg` and save an `observations` record. The actual image MIME type is supplied independently of that legacy storage filename. `detectedLabel`, `confidence`, and `isConfirmed` use existing model fields. Existing group mirroring is preserved. Offline analysis works; cloud saving needs connectivity. Failed saves retain the image/details and reuse the same record ID for retry while Explore remains mounted. This is not a durable offline upload queue; do not close/sign out before retrying an unsaved discovery. The UI explicitly offers discard confirmation.

Google references: [base model](https://developers.google.com/ml-kit/vision/image-labeling), [label map](https://developers.google.com/ml-kit/vision/image-labeling/label-map). Species-specific recognition requires a labeled local dataset, trained custom model, and independent accuracy evaluation; none was found in this Flutter app.

## Signing and release

Android release builds no longer silently use the debug signing key. Copy `android/key.properties.example` to the ignored `android/key.properties` and supply your own private keystore details. Without this file a release artifact is unsigned and cannot be submitted to Google Play. For store packaging run `flutter build appbundle --release` after configuring signing.

iOS signing uses the existing Runner bundle ID/team configuration. Configure an authorized distribution identity and provisioning in Xcode before archiving/exporting. No store submission or backend deployment is performed by this work.

See [release audit](docs/RELEASE_AUDIT.md) for screen inventory, verification evidence, and remaining blockers.

## Verification and release evidence

See [release audit](docs/RELEASE_AUDIT.md) for verified results and unresolved gates,
and [function/widget inventory](docs/FUNCTION_WIDGET_AUDIT.md) for every source declaration and coverage boundaries.

```sh
flutter analyze --no-pub
flutter test --no-pub --concurrency=1 --coverage
node --test tool/account_cleanup_test.cjs
python3 tool/audit_app.py
```

Optional readable-font fixture snapshots (not device QA):

```sh
flutter test --no-pub test/activity_layout_test.dart test/dashboard_layout_test.dart --dart-define=QA_SCREENSHOTS=true --update-goldens
```

Source verification does not certify store readiness. Native packaging is blocked by local disk capacity; signing, CocoaPods, real-device AI/camera/audio journeys and deployed Firebase policies/indexes/cleanup remain required. Backend source preparation is documented in [backend release notes](docs/backend-release/README.md); nothing was deployed.
