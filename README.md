# PresentMe

Personal, tamper-evident university attendance tracker for Android (with a Web dashboard for laptop viewing). Everything stays 100% on-device — no Firebase, no backend, no accounts, no analytics, and no interaction with any university portal.

## Features

- **Campus Geofencing (`native_geofence`)**: Automatically records campus arrival/departure during your class timetable (allows 15 min before start, configurable).
- **Scheduled Background Checks (`workmanager`)**: Runs one-off checks at slot start + 10 min (configurable) and mid-slot, plus a slot end + 5 min check that marks `Absent (no proof)` and sends a local notification if no proof exists.
- **Mock-GPS Rejection (`geolocator`)**: Checks `Position.isMocked` on every reading and never accepts mocked locations as proof.
- **Tamper-Evident Hash Chain (`crypto`)**: Every proof record is sealed with a SHA-256 hash over its fields + the previous record's hash (`GENESIS` -> ...). Use **Verify chain** in History to detect any edits.
- **Proof Card & Sharing (`share_plus`)**: Share GPS-verified proof as text or a rendered PNG card image.
- **Portal Reconciliation**: Mark `P` or `A` in History to mirror your university portal; any mismatch where the portal says `A` despite valid GPS proof is flagged in red (**Dispute: show your proof**).
- **Stats & Weekly Report**: Per-subject attendance %, "can skip N more classes" / "attend next N to reach target", and shareable weekly summaries.
- **JSON Backup & Restore**: Export/import all zones, subjects, timetable, settings, and proofs as JSON.

## Setup & Build

### Prerequisites
- Flutter stable (`3.50+`)
- Android SDK (`minSdk 24`, `flutter doctor --android-licenses` accepted)

### Run on Android (Debug)
```powershell
flutter pub get
flutter run
```

### Build Release APKs (Split per ABI, Obfuscated)
```powershell
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols
```
The generated APKs will be in `build/app/outputs/flutter-apk/`:
- `app-arm64-v8a-release.apk` (most modern Android phones)
- `app-armeabi-v7a-release.apk` (older 32-bit Android phones)
- `app-x86_64-release.apk` (emulators)

### Install & Update on Your Phone Without Uninstalling (Wireless ADB)
1. On your phone, enable **Developer Options → Wireless debugging** (Android 11+).
2. Tap **Pair device with pairing code** and run on your laptop (same Wi-Fi):
   ```powershell
   adb pair <PHONE_IP>:<PAIR_PORT>
   adb connect <PHONE_IP>:<DEBUG_PORT>
   ```
3. Now you can push code changes directly without uninstalling or losing your Hive attendance data:
   - **Live Hot Reload / Hot Restart while editing:**
     ```powershell
     flutter run
     ```
   - **In-place APK upgrade (keeps all app data):**
     ```powershell
     adb install -r build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
     ```

Or copy `app-arm64-v8a-release.apk` to your phone and open it to install.

### Build Web Dashboard (Laptop)
```powershell
flutter build web
```
*(Background geofencing, WorkManager, and battery checks are disabled on Web; use it to view history, stats, proofs, manual entries, and import/export backups.)*

## Production Deployment (Supabase + Cloudflare Pages + Shorebird)

### 1. Supabase Backend (Auth, Postgres, ML Dataset & Hidden Gemini Key)
1. Create a free project at **supabase.com**.
2. Open **SQL Editor** and run [`supabase/schema.sql`](supabase/schema.sql) (creates tables, RLS policies, `delete_my_account()`, and `ml_training_attendance_dataset` view).
3. Deploy the Gemini AI proxy Edge Function (keeps your free Gemini key off the client):
   ```powershell
   supabase secrets set GEMINI_API_KEY=your_free_gemini_key
   supabase functions deploy extract-timetable
   ```
4. **Prevent Supabase 7-day pause:** In your GitHub repo **Settings → Secrets → Actions**, add `SUPABASE_URL` and `SUPABASE_ANON_KEY`. [`.github/workflows/keepalive.yml`](.github/workflows/keepalive.yml) pings it every 3 days automatically.
5. **Export ML Training Data:** Query `select * from public.ml_training_attendance_dataset;` in Supabase SQL Editor (or export as CSV/Parquet via `service_role`).

### 2. Deploy Web App on Cloudflare Pages (Free)
```powershell
flutter build web --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```
Upload `build/web` to **Cloudflare Pages** (or connect your Git repo with that build command).

### 3. Silent Mobile Updates Without Play Store (Shorebird)
```powershell
shorebird init
shorebird release android -- --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
# Later, push silent Dart/UI updates with zero user prompt:
shorebird patch android
```

### 4. Sign Release APK With Your Own Keystore
Before distributing publicly, replace the debug `signingConfig` in `android/app/build.gradle.kts` with your own release `.jks` keystore (`key.properties`).

## Testing
```powershell
flutter analyze
flutter test
```

## Troubleshooting Background Tracking

1. **Location must be "Allow all the time"**: Open **Setup → Permissions Health-Check** and complete Steps 1–4 until all indicators are green.
2. **Disable Battery Optimization**: Android Doze mode can delay WorkManager tasks if battery optimization is enabled for PresentMe.
3. **OEM Battery Killers (Xiaomi, Vivo, Oppo, Samsung)**:
   - **Xiaomi (MIUI / HyperOS)**: Enable *Autostart*, set Battery saver to *No restrictions*, and lock PresentMe in Recent Apps.
   - **Vivo (FuntouchOS)**: Allow *High background power consumption* in Settings → Battery.
   - **Oppo / Realme (ColorOS)**: Enable *Allow background activity* and *Auto-launch*.
   - **Samsung (OneUI)**: Remove PresentMe from *Sleeping apps* / *Deep sleeping apps* under Device care → Battery.
   - See [dontkillmyapp.com](https://dontkillmyapp.com) for device-specific steps.
4. **GPS Accuracy Indoors**: If GPS takes too long inside concrete classrooms, use **Check in now** near a window or outdoors as you walk into class.
