# Food Buzz

Food Buzz is a Flutter MVP scaffold for an AI-powered restaurant growth platform. It connects restaurants with nearby creators using Square POS traffic signals, creator validation, matching, campaign invites, payments, notifications, and admin operations.

## What is implemented

- Flutter-ready app source for iOS, Android, and Web.
- Riverpod and GoRouter app architecture.
- Demo role gate for restaurant, creator, and admin shells.
- Restaurant dashboard with traffic insight, boost creation, creator recommendations, and lifecycle status.
- Creator invite feed with accept, reject, and post submission actions.
- Admin dashboard for creator review, boost lifecycle, post verification, sync logs, support, and payout visibility.
- Business logic for traffic baselines, traffic drops, boost transitions, distance scoring, keyword similarity, and creator ranking.
- Supabase migration with core tables, pgvector/PostGIS extensions, RLS policies, and helper SQL functions.
- Supabase Edge Function stubs for Square sync, Phyllo sync, Stripe Checkout, and FCM notifications.
- Unit and widget test targets.

## Local setup

This workspace does not currently have Flutter or Dart installed. After installing Flutter, run:

```sh
flutter pub get
flutter test
flutter run -d chrome
```

To run with real Supabase auth using `.env`, use:

```sh
bash scripts/run_with_env.sh -d chrome
bash scripts/run_with_env.sh -d 47311JEKB04019
```

The app reads only these public client values through `--dart-define`:

```txt
SUPABASE_URL
SUPABASE_ANON_KEY
```

Do not ship `SUPABASE_SERVICE_ROLE_KEY` in the Flutter app.

For mobile:

```sh
flutter run -d ios
flutter run -d android
```

## Supabase setup

1. Create a Supabase project.
2. Enable Google and Apple auth providers if needed.
3. Apply the SQL migrations in `supabase/migrations` in filename order.
4. Deploy the functions in `supabase/functions`.
5. Copy `.env.example` to `.env` and fill provider credentials.

For email auth, enable the Email provider in Supabase Auth. If email confirmations are on, new users must confirm before signing in.

If users were created before the app tables existed, run the backfill migration:

```txt
supabase/migrations/202605260002_backfill_existing_auth_users.sql
```

## MVP integration modes

- Square: sandbox OAuth and aggregated order sync.
- Phyllo: staged creator connection and metric import.
- Stripe: test-mode Checkout authorization, manual capture/reconciliation.
- Firebase Cloud Messaging: device-token registration and notification send path.
- Twilio: support ticket creation with SMS/callback workflow staged for admin.

## Beta acceptance loop

Restaurant creates boost -> creators are matched -> invites are sent -> creator accepts -> post is submitted -> admin verifies -> payout is marked -> boost is completed.
