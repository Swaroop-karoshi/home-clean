# Supabase Cloud Backend Setup

HomeClean uses **Supabase** (PostgreSQL + Authentication + Row Level Security) for cloud persistence of cleaning history, analytics, robot metadata, and monitoring events.

> [!NOTE]
> Real-time robot control over local Wi-Fi WebSockets **never** depends on Supabase or internet access. If Supabase is not configured or the device is offline, the app stores cleaning sessions locally in `SharedPreferences` and syncs them once connected and signed in.

## 1. Create Project & Run Migration

1. Create a new project in [Supabase](https://supabase.com/dashboard).
2. Open **SQL Editor** and run the contents of `supabase/migrations/001_initial_schema.sql`.
3. In **Authentication -> Providers**, ensure **Email** is enabled.

## 2. Configure Flutter App

Pass your Supabase URL and Anon Key via `--dart-define` at build/run time (never commit production keys into source control):

```bash
flutter run \ --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \ --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

Or for an Android release APK:

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

When `SUPABASE_URL` or `SUPABASE_ANON_KEY` is omitted, the app runs gracefully in **Local-Only Mode** and clearly indicates cloud sync is unconfigured in Settings.
