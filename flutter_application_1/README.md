# Biker Social App (Flutter)

## Supabase Setup
1. Copy `env/supabase.example.json` to `env/supabase.dev.json`.
2. Paste your anon key into `SUPABASE_ANON_KEY`.
3. Run:

```bash
flutter run --dart-define-from-file=env/supabase.dev.json
```

The app reads these keys in `lib/app/supabase_bootstrap.dart`.

## Auth + Profiles Table
1. In Supabase dashboard, enable `Authentication > Providers > Email`.
2. Open SQL editor and run:
   - `supabase/sql/001_profiles.sql`
3. In app:
   - unauthenticated users see auth screen
   - after login/signup, app bootstraps `profiles` row automatically
   - profile tab includes `Sign Out`

## Dashboard Values
- `SUPABASE_URL`: `https://thodplyfqtkopeipgpab.supabase.co`
- `SUPABASE_ANON_KEY`: use your project anon public key
