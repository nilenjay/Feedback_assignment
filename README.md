# FeedbackFlow

**Local-first user feedback collection for Android.**

FeedbackFlow is a Flutter application that collects structured user feedback, stores it on the device, preserves supporting media, and lets the authenticated device owner export their own records as a protected CSV file.

The application is the implementation submitted for the RemoteWard User Feedback Collection Application assignment. A separate [Technical Implementation & Design Document](docs/REMOTEWARD_SUBMISSION_DOCUMENT.md) covers the design rationale and engineering decisions in more depth.

## Project Overview

FeedbackFlow solves the problem of capturing usable bug reports without requiring a backend service. A person can sign in with Google, enter their contact details, describe an issue, attach photos or a video, and submit the report. The application also captures the device model and Android version automatically.

Reports are persisted in a local SQLite database. Attachments are copied into permanent device storage rather than retained as temporary picker paths. The signed-in Firebase account is the authoritative device owner, while the submitter details may describe a different person using the device.

The owner can later export only their own saved reports to a CSV file. Export requires a fresh device authentication and includes protection against spreadsheet formula injection.

## Features

- **Firebase Google authentication** with session restoration and sign-out.
- **Authenticated device-owner access** using the current Firebase user as the authoritative owner identity.
- **Submitter details collection** for full name, email address, and optional contact number.
- **Bug/issue description** with validation from 10 to 1,000 characters.
- **Image and video attachments** through `image_picker`, with up to five attachments per report.
- **Device information collection** using `device_info_plus`.
- **Local SQLite persistence** with foreign keys, indexes, and transactional writes.
- **Permanent media storage** through Android `MediaStore.Downloads` or an app-private fallback.
- **Owner-specific feedback retrieval** by authenticated Firebase UID.
- **Biometric/device-credential protected CSV export** through `local_auth`.
- **CSV formula-injection protection** for all exported data fields.
- **Downloads storage behavior** under `Download/FeedbackFlow/` on supported Android versions.

## Application Workflow

### Authentication and feedback collection

```text
Login
  -> User Details
  -> Bug Description
  -> Media Collection
  -> Thank You
  -> User Details
```

1. **Session check** — the splash screen restores an existing Firebase session.
2. **Login** — an unauthenticated user signs in with Google.
3. **User Details** — the submitter enters a name, email address, and optional contact number. These details can differ from the signed-in Google account.
4. **Bug Description** — the submitter describes what happened. The report requires at least 10 characters and is limited to 1,000.
5. **Media Collection** — the submitter may add up to five image and video attachments in total, reviews the automatically collected device description, and submits.
6. **Thank You** — the application confirms that the report was saved locally. The user can start a new report immediately, or the app returns automatically after four seconds.
7. **New report** — the draft is reset and the user returns to User Details.

The feedback draft is held in a shared `FeedbackDraftBloc` while navigating between steps, so moving backwards does not discard entered text or selected attachments.

### CSV export workflow

The export control is available on the User Details step.

```text
Current Firebase owner
  -> Load owner-scoped feedback
  -> Stop if no feedback exists
  -> Verify every record belongs to the owner
  -> Request device authentication
  -> Generate CSV
  -> Save to Downloads or app-private fallback
```

- No authentication prompt is shown when there is nothing to export.
- Every export attempt requires a fresh authentication.
- Device credentials are accepted when biometrics are unavailable or not enrolled.
- Canceled or failed authentication produces no CSV file.
- A success message reports the record count, generated filename, and storage location.

## Technology Stack

| Area | Technology |
| --- | --- |
| Application | Flutter 3.44.5 stable, Dart 3.12.2 |
| State management | `flutter_bloc` 9.x |
| Architecture | Feature-first Clean Architecture |
| Authentication | Firebase Authentication, Google Sign-In |
| Local database | SQLite through `sqflite` |
| Dependency injection | `get_it` |
| Navigation | `go_router` |
| Media selection | `image_picker` |
| Device details | `device_info_plus` |
| Device authentication | `local_auth` |
| CSV generation | `csv` with UTF-8 BOM |
| Android integration | Kotlin `MethodChannel`, `MediaStore.Downloads`, app-private files |
| UI motion | `flutter_animate` |
| Testing | `flutter_test`, `sqflite_common_ffi`, fakes and widget tests |

The application uses a single Android method channel, `feedback_flow/media_store`, for media storage, media deletion, and CSV storage.

## Architecture

The codebase is organised by feature, with each feature split into data, domain, and presentation layers where applicable.

### Responsibilities

| Area | Responsibility |
| --- | --- |
| `app` | Bootstrap, dependency injection, routing, theme, and the bootstrap error screen. |
| `core` | Shared failures, Firebase initialisation, SQLite service, media storage and naming, biometric authentication, constants, and reusable widgets. |
| `auth` | Google/Firebase authentication, session observation, sign-in and sign-out use cases, auth BLoC, splash, and login UI. |
| `feedback` | Feedback draft and validation, device information, media picking, SQLite persistence, submission use case, and the three workflow pages. |
| `export` | Current-owner resolution, owner-scoped export use case, CSV generation, device authentication, Android CSV storage, export BLoC, and export UI. |
| `home` | No separate home feature remains. The `/` route redirects to `/feedback/user-details` for authenticated users. |

### Directory tree

```text
feedback_flow/
├── android/
│   └── app/src/main/kotlin/com/example/feedback_flow/
│       └── MainActivity.kt
├── assets/images/
├── docs/
│   └── REMOTEWARD_SUBMISSION_DOCUMENT.md
├── ios/
├── lib/
│   ├── app/
│   │   ├── di/injection.dart
│   │   ├── router/
│   │   ├── theme/
│   │   ├── app.dart
│   │   ├── bootstrap.dart
│   │   └── bootstrap_error_app.dart
│   ├── core/
│   │   ├── constants/app_constants.dart
│   │   ├── errors/app_failure.dart
│   │   ├── services/
│   │   │   ├── authentication/biometric_authentication_service.dart
│   │   │   ├── database/
│   │   │   ├── media/
│   │   │   └── firebase_bootstrap.dart
│   │   └── widgets/
│   ├── features/
│   │   ├── auth/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   ├── feedback/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   └── export/
│   │       ├── data/
│   │       ├── domain/
│   │       └── presentation/
│   └── main.dart
├── test/
│   ├── app/
│   ├── core/
│   ├── features/
│   ├── support/
│   └── widget_test.dart
├── analysis_options.yaml
├── pubspec.yaml
└── README.md
```

## Database Design

The SQLite database is named `feedback_flow.db` and currently uses schema version 1.

### Tables

| Table | Columns | Notes |
| --- | --- | --- |
| `device_owners` | `uid` (PK), `email`, `display_name`, `last_seen_at` | One row per authenticated Firebase owner. |
| `feedback` | `id` (PK), `owner_uid` (FK), `user_name`, `user_email`, `contact`, `description`, `device_description`, `created_at` | One row per submitted report. |
| `feedback_media` | `id` (PK), `feedback_id` (FK), `file_name`, `media_type`, `mime_type`, `storage_uri`, `created_at` | Media metadata for a report. `media_type` is restricted to `image` or `video`. |

### Relationships and constraints

- `feedback.owner_uid` references `device_owners.uid` with `ON UPDATE CASCADE` and `ON DELETE RESTRICT`.
- `feedback_media.feedback_id` references `feedback.id` with `ON DELETE CASCADE`.
- Foreign-key enforcement is enabled with `PRAGMA foreign_keys = ON`.
- Indexes exist on `feedback.owner_uid`, `feedback.created_at`, and `feedback_media.feedback_id`.
- Dates are stored as UTC ISO-8601 text.

### Owner isolation

- The authenticated Firebase UID is the authoritative owner identity.
- Feedback queries always filter by `owner_uid`.
- Single-record lookup filters by both feedback ID and owner UID.
- Blank owner UIDs return no records.
- The export use case re-checks every retrieved record against the current owner before continuing.
- Submitter name, email, and contact fields are report details, not authentication identities.

### Transactional persistence

Saving a report uses one SQLite transaction to:

1. Upsert the device owner.
2. Insert the feedback row.
3. Batch-insert media metadata rows.
4. Verify the stored report and media counts before committing.

Any error rolls back the transaction.

## Media Storage

### Primary Android behavior

On Android 10 (API 29) and later, media is written through `MediaStore.Downloads` on the primary external volume.

- Location: `Download/FeedbackFlow/Media`
- Inserted with `IS_PENDING = 1`
- Copied and flushed before publication
- Published by setting `IS_PENDING = 0`
- Publication verified before returning success
- Incomplete MediaStore entries deleted when an exception occurs

### Fallback behavior

- On Android 9 (API 28) and lower, media is written directly to app-private storage.
- On API 29+, a MediaStore failure falls back to app-private storage when possible.
- App-private media location: `filesDir/feedback_media`
- App-private writes use a temporary `.part` file and a rename to finalize.
- Failed app-private writes remove partial and target files.

CSV files use the same storage strategy with different destinations:

| Content | Primary location | Fallback location |
| --- | --- | --- |
| Media | `Download/FeedbackFlow/Media` | `filesDir/feedback_media` |
| CSV export | `Download/FeedbackFlow/Exports` | `filesDir/feedback_exports` |

### Permissions

The merged Android manifest declares `INTERNET`, `ACCESS_NETWORK_STATE`, `USE_BIOMETRIC`, and `USE_FINGERPRINT` limited to API 28 and below.

The application does **not** request broad storage permissions such as `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE`, `MANAGE_EXTERNAL_STORAGE`, or media-specific read permissions. Scoped MediaStore writes do not require them on API 29+.

### Cleanup

- If media copying fails during submission, already-copied files are deleted.
- If the database write fails after media copying, copied files are deleted.
- Cleanup failures are reported as orphaned media URIs rather than silently ignored.
- The UI warns when copied files could not be removed.

## CSV Export

### Columns

The CSV contains exactly these five columns, in this order:

| Column | Source |
| --- | --- |
| `Device Owner` | Signed-in Firebase display name and email, or email fallback. |
| `User Details` | Submitter name and email, plus `Contact:` when a contact number exists. |
| `Bug/Issue Description` | Submitted issue description. |
| `User Device Description` | Collected device model and OS description. |
| `Media Links` | Permanent `content://` or `file://` media URIs joined with `;`. |

Temporary picker paths are excluded from `Media Links`, so multiple permanent media references are preserved without leaking transient paths.

### Authentication and owner scope

- The owner is read from Firebase `currentUser`.
- The export does not accept a UID from the UI.
- Feedback is loaded only for the current owner UID.
- Ownership is checked again before authentication and generation.
- Device authentication is performed for every export attempt.
- Biometrics and device credentials are both accepted.
- Cancellation, lockout, unavailable authentication, and missing screen lock are reported as typed failures.

### File naming and storage

Generated filename format:

```text
FeedbackFlow_Export_yyyy-MM-dd_HHmmss_SSS.csv
```

The timestamp uses the device's local time. Files are encoded with a UTF-8 BOM and saved as `text/csv`.

- API 29+: `Download/FeedbackFlow/Exports`
- API 28 and below: `filesDir/feedback_exports`
- API 29+ MediaStore failure: app-private fallback when possible

### Formula-injection protection

All five data fields are protected before CSV encoding. If the first meaningful character is `=`, `+`, `-`, or `@` after leading whitespace/control characters, or if the leading control run contains a tab or carriage return, the field is prefixed with an apostrophe. Values that already begin with an apostrophe are not prefixed again.

This preserves normal CSV escaping for commas, quotes, multiline text, and Unicode while preventing spreadsheet applications from interpreting submitted content as formulas. The required headers are unchanged.

The raw CSV contains the protective apostrophe; spreadsheet applications normally treat it as a text marker rather than visible content.

## Firebase Configuration and Setup

The project uses native Firebase configuration. `Firebase.initializeApp()` is called without `DefaultFirebaseOptions`, and `lib/firebase_options.dart` is not present or used.

### Android setup

1. Create a project in the Firebase Console.
2. Add an Android application with package name:
   `com.example.feedback_flow`
   If the package is changed, update `applicationId` and `namespace` in `android/app/build.gradle.kts` and register the new package in Firebase.
3. Enable **Authentication > Sign-in method > Google**.
4. Configure the OAuth consent screen if the Firebase project requires it.
5. Add SHA-1 and SHA-256 fingerprints for the debug and release signing keys to the Android app in Firebase project settings.
6. Download `google-services.json`.
7. Place it at:
   `android/app/google-services.json`
8. Rebuild the application after adding or replacing the configuration.

The `com.google.gms.google-services` Gradle plugin is already applied in `android/app/build.gradle.kts`.

To list local Android signing fingerprints from the project:

```powershell
cd android
.\gradlew signingReport
```

On macOS or Linux, use `./gradlew signingReport`.

### Local configuration files are not committed

The following files are excluded by `.gitignore` and must remain local:

```text
android/app/google-services.json
ios/Runner/GoogleService-Info.plist
lib/firebase_options.dart
```

Do not commit Firebase credentials, service-account JSON, private keys, or API secrets. The checked-in repository documentation does not contain any Firebase values.

### iOS status

The repository contains an iOS Runner shell, but the implemented media and CSV storage channel is Android-specific. `ios/Runner/GoogleService-Info.plist` is absent, and the iOS URL scheme configuration required by Google Sign-In is not present.

Therefore, Android is the fully implemented target. Full iOS support would require Firebase iOS configuration, Google Sign-In URL scheme setup, and a native iOS storage implementation. Adding `GoogleService-Info.plist` alone would not make the media and export features functional.

## Installation and Execution

### Prerequisites

- Flutter 3.44.5 stable or a compatible Flutter release
- Dart 3.12.2
- Android Studio and Android SDK
- JDK 17
- Android device or emulator with API 24 or higher
- A configured Firebase Android application

### Commands

```bash
flutter doctor
flutter pub get
```

Add `android/app/google-services.json`, then run:

```bash
flutter run
```

Quality and build commands:

```bash
flutter analyze
flutter test
flutter build apk --debug
```

The debug APK is written to:

```text
build/app/outputs/flutter-apk/app-debug.apk
```

Without a valid Firebase configuration, the application displays its bootstrap error screen instead of starting the workflow.

## Testing

Latest verified results for the current implementation:

| Check | Result |
| --- | --- |
| `flutter test` | 129 tests passed, 0 failed |
| `flutter analyze` | No issues found |
| `dart format --output=none --set-exit-if-changed lib test` | 114 files checked, 0 changed |
| `flutter build apk --debug` | Successful |

Automated coverage includes authentication BLoCs, feedback validation and draft state, SQLite persistence through `sqflite_common_ffi`, media naming and channel protocol, CSV generation and formula protection, biometric error mapping, export orchestration, and widget flows including responsive layouts and draft preservation.

These results verify automated behavior only. Real-device biometric prompts, MediaStore Downloads behavior, and app-private fallback writes were not manually verified in this environment.

## Limitations

- No real Android hardware or emulator verification was performed for biometric authentication, MediaStore writes, or file readability.
- The fully implemented native workflow targets Android. iOS and desktop platform folders are scaffolding; the media and CSV method channel is Android-only.
- Data is local to the device. There is no cloud backup, synchronization, or server-side recovery.
- There is no saved-feedback browsing screen or export history. Export is the current way to inspect owner-scoped saved records.
- Media files removed externally are not automatically reconciled with the local database.
- Process termination during an in-progress media or CSV copy is not recovered beyond normal exception cleanup.
- Formula-injection protection was verified through generated CSV output, not through manual Excel or Google Sheets testing.

## Future Improvements

- **Cloud backup and synchronization** so reports survive device loss and can be reviewed across devices.
- **Media lifecycle management** for detecting externally deleted files, orphan cleanup, and storage usage controls.
- **Accessibility improvements** such as expanded screen-reader labels, larger-text review, and keyboard navigation checks.
- **Additional integration testing** on physical Android devices and emulators, including biometrics, MediaStore, and fallback paths.
- **Better export history and management** with an in-app list of generated exports, record previews, and deletion controls.
- **Cross-platform storage verification** and native implementations for iOS and desktop if those targets become supported.
- **A local feedback dashboard** for browsing, filtering, and reviewing owner-scoped submissions.

## License

No license has been specified for this project. There is no `LICENSE` file in the repository.
