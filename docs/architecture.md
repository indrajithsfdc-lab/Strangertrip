# Strangertrip MVP architecture

This repository follows the supplied brief: a mobile-first social travel marketplace for hosted group trips, identity verification, group chat, shared expenses and reviews.

## Core journey
1. Register/sign in with Supabase Auth.
2. An Auth trigger creates a profile with KYC status `unverified`.
3. A trusted KYC provider integration updates KYC status after signature-verified webhooks.
4. Verified users publish trips.
5. Travelers discover trips and request to join.
6. Hosts approve requests using a PostgreSQL function with row locking to prevent overbooking.
7. Only hosts and approved members can access trip chat.
8. Participants coordinate expenses and write reviews.

## Security invariants
- Supabase Auth owns credentials; no password column is stored in profiles.
- Clients cannot update KYC status.
- Only verified users can create trips.
- Host approval locks the trip row and decrements seats atomically.
- Chat access is enforced by RLS.
- Storage buckets restrict uploads to image MIME types and 5 MiB.
- Never commit service-role keys, payment secrets or webhook secrets.

## Not yet production implemented
KYC provider verification, payment settlement and refunds, push notification delivery, Mapbox, SOS dispatch, moderation dashboard, polls, full realtime typing/unread indicators, and complete tests require provider credentials and further implementation. Do not emulate escrow with an in-memory timer. Do not store raw government ID images.
