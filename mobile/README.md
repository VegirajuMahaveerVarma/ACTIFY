# ACTIFY Mobile

Flutter client for ACTIFY.

## Local setup

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

The Android/iOS platform folders are intentionally not committed. Generate the native project files once with `flutter create .` from this directory before building a platform application.

### Backend URL

For the Android emulator, the default API URL is `http://10.0.2.2:8000`. For a physical device, use the computer's reachable LAN address.

```bash
flutter run --dart-define=ACTIFY_API_URL=http://10.0.2.2:8000
```

### Supabase sign-in and persistent tasks

Create a Supabase project, apply the SQL in `database/schema.sql` and `database/migrations/`, then pass the project's URL and anon/publishable key:

```bash
flutter run \
  --dart-define=ACTIFY_API_URL=http://10.0.2.2:8000 \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

The backend must also have the same `SUPABASE_URL` and `SUPABASE_ANON_KEY` values. Do not use a service-role key in the Flutter app. When the Supabase values are omitted, the app runs in local-development mode against the backend's in-memory store.

Voice capture uses the device speech-recognition service and may require microphone/speech permission in the generated native project. Text capture remains available when speech recognition is unavailable.
