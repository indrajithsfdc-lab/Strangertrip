# Strangertrip

A mobile-first social travel marketplace for discovering hosted group trips, requesting seats, coordinating with approved travelers and sharing trip costs.

## Stack
- Expo + React Native + TypeScript
- Expo Router
- Supabase Auth, PostgreSQL, Row Level Security and Storage

## Run locally
1. Install Node.js LTS.
2. Copy `.env.example` to `.env` and set your Supabase project URL and anon key.
3. Run `npm install`.
4. Run `npx expo start`.

## Supabase setup
1. Create a Supabase project.
2. Apply `supabase/migrations/202701010001_initial_schema.sql` in the SQL editor or with the Supabase CLI.
3. Enable Google OAuth and Phone providers in Supabase Auth and configure redirect URLs.
4. The migration creates `avatars` and `trip-covers` buckets with image type and 5 MiB limits.
5. Configure the app's deep-link callback for `strangertrip://auth/callback`.

## Included
- Expo mobile app shell and email/password authentication
- Google OAuth initiation
- Trip discovery feed and destination search
- Trip creation screen with database-enforced KYC gate
- Supabase schema for profiles, KYC references, trips, members, itinerary, messages, expenses and reviews
- RLS policies for profiles, trips, membership, chat, expenses and reviews
- Atomic host approval function using row locks
- Pre-acceptance contact masking helper

## Security and production readiness
The supplied source text included illustrative snippets and placeholder provider code, not a complete production application. This repository implements the mobile foundation and core database controls. KYC provider webhook verification, phone OTP UI, realtime chat/polls, push notifications, map integration, payments/settlement/refunds, SOS, reporting/blocking, moderation dashboard and automated tests are not yet implemented. Never store raw government ID images or expose service-role/payment/webhook secrets to the client. Do not simulate escrow with in-memory timers.

## Environment
See `.env.example`. Commit no real secrets.
