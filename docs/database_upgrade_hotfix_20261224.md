# Shared SQLite upgrade regression (2026-12-24)

## Findings

- Main after the 22 December integration is based on `c5b80d4` (PR #214, following PR #212). The two settings screens and Evidence Growth all use `AppDatabase.instance()` and the same `quotes.db`. They do not need a working AI endpoint to read local settings or history.
- The historical branch versions we inspected use versions 33, 35, 37 and 38. Several different schemas were shipped at version 38; checking only `user_version` is insufficient.
- A definite shared failure path: the previous open awaited `QuoteKnowledgeSchema.ensure` unconditionally, then closed the shared database when that optional module threw. Knowledge migration also used a non-atomic PRAGMA/ALTER sequence, so concurrent initializers could both see the old columns and the second ALTER would raise a duplicate-column exception. Separate SQLite connections reproduce this error; an incompatible knowledge table reproduces the shared-open failure.
- Optional module migrations were also inside the host upgrade callback, and creation of the KV configuration table was inside a catch-all self-help migration. Evidence Growth cached a failed ensureTables future and did not turn off the loading indicator when its initial DAO query failed.
- No device Logcat/database file was supplied. These are verified source-level defects and plausible explanations for the screenshots, not proof of the exact SQLite exception on that particular phone.

## Repair

1. Retain the application documents path, existing rows, IDs and tables. No replacement database, destructive downgrade, clear-data instruction, or reset of API keys. Version 39 represents the new shared repair; actual schema checks run even on subsequent opens at version 39.
2. Repair shared configuration and legacy task/quote columns additively. Move optional feature migrations out of the version upgrade callback, isolate their failures, and serialize schema changes using SQLite transactions. Preserve the native scheduler contract and bound the method-channel wait.
3. The knowledge migration checks/adds columns in one transaction. If a genuinely incompatible optional schema still fails, preserve its records and permit the other host features to read; the feature's DAO can retry without closing the shared database.
4. Make Evidence Growth initialization retryable and show a diagnostic code rather than a permanent spinner. Settings explicitly reports a failed read and continues to prevent saving defaults over existing credentials when loading failed.
5. The APK CI workflow runs the database open and upgrade tests before building. These are host SQLite fixture tests, not Android device instrumentation.

## Device verification

Install the resulting APK **over** the existing installation using the same signing identity. Do not uninstall, clear app storage, or downgrade to an older database version. Verify saved AI configuration (without exposing secrets), module switches, pre-existing quotes/tasks, six-module trial history, and restart the app. If any page still fails, capture its diagnostic code and a redacted Logcat extract containing `[AppDatabase]` and `SQLite`.

## Local verification

Using Flutter 3.35.3 and the system SQLite shared library:
- Baseline `c5b80d4`: the injected optional-schema incompatibility aborts the host open with `no such column: parent_id`; the concurrent old knowledge migration fails with `duplicate column name: strategy`.
- Patched code: both reproductions pass. Five host database smoke/upgrade tests passed, including the old v33 upgrade and preservation of a saved growth trial. Another 59 existing tests passed across quote knowledge, Evidence Growth, settings dashboard (including provider/module controls), Zhaojian and Kindling. Targeted Dart analysis reported no errors; existing warnings/infos remain.
- This verifies the migration failure path on SQLite and the Flutter UI/DAO behavior. An APK coverage-install test on the actual Android device is still required.
