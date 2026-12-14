# UniRide backend

Express 5 + TypeScript API for the UniRide (uniTrans) Flutter app: Supabase PostgreSQL,
JWT auth with OTP password reset (Gmail), trips, reservations with a 10-minute seat hold,
Safepay checkout (mock gateway locally), FCM push notifications and admin routes.

## Local setup

```bash
cd backend
npm install
cp .env.example .env      # fill in DATABASE_URL, JWT_SECRET, ADMIN_* (never commit .env)
npm run db:setup          # creates tables + seeds the 5 demo routes
npm run seed              # creates the admin account from ADMIN_EMAIL/ADMIN_PASSWORD
npm run dev               # http://localhost:4000
```

`DATABASE_URL` is the Supabase **Session pooler** URI (Connect > Connection string > Session pooler).
The schema keeps `PAYMENT_PROVIDER=mock` locally; the mock checkout page is served at
`/api/payments/mock/checkout?tracker=...` (the `checkoutUrl` returned by `/api/payments/checkout`).

## Postman

Import `postman/UniRide.postman_collection.json` and set `baseUrl` (default `http://localhost:4000`).
Register or login as a student (sets `{{token}}`), call **List trips** (sets `{{tripId}}`),
then **Create reservation** → **Create checkout** → open the returned checkoutUrl or call
**Complete mock payment** → **Payment status**. The Admin folder needs **Login (admin)** first.

## Deploy (Vercel)

- Import the `UniRide` repo in Vercel, set Root Directory to `backend`.
- Add environment variables: `DATABASE_URL`, `JWT_SECRET`, `PUBLIC_APP_URL` (the Vercel URL),
  `NODE_ENV=production`, `PAYMENT_PROVIDER=safepay` + `SAFEPAY_*`, `GMAIL_USER`, `GMAIL_APP_PASSWORD`,
  `FIREBASE_SERVICE_ACCOUNT_JSON`.
- Safepay webhook URL: `https://<your-vercel-domain>/api/payments/webhook`.

## API overview

| Method | Path | Notes |
| --- | --- | --- |
| GET | `/api/health` | status + payment provider |
| POST | `/api/auth/register` | student account |
| POST | `/api/auth/login` | returns `{ user, token }` |
| GET | `/api/auth/me` | bearer token |
| POST | `/api/auth/forgot-password` | emails 6-digit OTP |
| POST | `/api/auth/verify-reset-otp` | returns `{ user, token }` |
| POST | `/api/auth/password` | change password (auth) |
| GET | `/api/trips` | optional `boardingStop`, `university`, `ac`, `maxFare` |
| GET | `/api/trips/:id` | trip with stops |
| POST | `/api/reservations` | `{ tripId, boardingStop, destinationUniversity }` → 10-min hold |
| GET | `/api/reservations/me` | own reservations |
| GET | `/api/reservations/:id` | own reservation |
| DELETE | `/api/reservations/:id` | cancel + release seat |
| POST | `/api/payments/checkout` | `{ reservationId }` → `{ checkoutUrl, payment }` |
| GET | `/api/payments/:id/status` | polls gateway, confirms reservation on success |
| POST | `/api/payments/webhook` | Safepay webhook (`x-sfpy-signature`), raw JSON |
| POST | `/api/devices` | register FCM token `{ token, platform }` |
| POST | `/api/devices/unregister` | remove FCM token |
| GET | `/api/admin/overview` | counts + revenue (admin) |
| GET | `/api/admin/users` | all accounts (admin) |
| DELETE | `/api/admin/users/:id` | delete student (admin) |
| GET/POST | `/api/admin/trips` | list / create trips (admin) |
| PUT/DELETE | `/api/admin/trips/:id` | update / delete trip (admin) |
| GET | `/api/admin/reservations` | all reservations with student info |
| GET | `/api/admin/payments` | all payments with student info |

Push notifications (FCM): reservation confirmed, reservation cancelled, reservation expired
(hold ran out) and payment failed.
