# FieldLog

## Run

Tested on an Android emulator with Flutter 3.47.7 stable and Dart 3.13.5. Browser support is untested. Start an emulator or connect an Android device, then run:

```sh
flutter pub get && flutter run
```

## How it works

Hive saves each visit in the app's documents directory in the `visits` box. Its automatically assigned integer key is the local visit ID. The optional photo is stored as bytes in the same record.

Today's visits appear newest first. Each starts as **Pending** and becomes **Synced** after a local stub acknowledges it. The stub receives the ID and full visit, including the photo, but uploads nothing.

Sync runs after saving, on reconnect, and when online at startup or resume. It includes older pending visits. After a failed pass, the app schedules another attempt in 10 seconds unless another sync is already requested.

## How I checked it

- `flutter analyze` found no issues.
- `flutter test` passed all 3 tests covering offline entry, database reopening and retry across dates.
- On Android I checked camera capture, gallery selection and removal. A visit and photo survived an offline force-stop and restart. Reconnecting changed Pending to Synced without adding a duplicate.

## Known limits

The stub simulates availability from connectivity. Retries require the app to run. No test covers the 10-second retry timer itself.

## What I'd do next

- Give each visit a UUID so a server can recognize retries and avoid saving duplicates.
- Double the wait after each failure up to a limit, and use Android WorkManager to schedule background sync even when the app is closed.
- Test that if the first sync fails while online, the app retries after 10 seconds and marks the visit as synced without a reconnect.

## How it was built

I used Codex to help me design and test both screens in Flutter. To keep offline syncing simple, I used each saved visit as its own queue entry. If the app closes before a visit syncs, the visit stays on the phone and the app can retry when it reopens.
