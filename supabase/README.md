# JamCon backend

Supabase holds the accounts, the data and the photos. The rules live in the
database, so the app cannot get around them.

- `migrations/`: tables, booking rules, access rules, file storage and timed
  jobs.
- `functions/checkout`: starts a bKash payment for a held shift.
- `functions/bkash-callback`: where bKash sends the payer afterwards. Takes the
  payment and confirms the booking.
- `functions/jobs`: every minute, sends refunds and phone notifications and
  looks again at payments without an answer.

## Setting up a project

1. `supabase link --project-ref <ref>`, `supabase db push`,
   `supabase functions deploy`.
2. In the SQL editor, tell the timed jobs where the functions are:
   `select vault.create_secret('https://<ref>.supabase.co', 'project_url');`
3. Authentication > URL Configuration: site URL `jamcon://auth`, redirect URL
   `jamcon://auth`. Turn on email confirmation and set an SMTP server. The
   built-in one only sends a few emails per hour.
4. Edge Functions > Secrets:

   | Secret | What for |
   | --- | --- |
   | `BKASH_USERNAME`, `BKASH_PASSWORD`, `BKASH_APP_KEY`, `BKASH_APP_SECRET` | bKash. Test mode unless `BKASH_BASE_URL` is set to the live address. |
   | `FIREBASE_SERVICE_ACCOUNT` | Phone notifications: the service account's JSON. |

5. Make yourself the admin, after registering in the app:
   `update public.profiles set is_admin = true where id = (select id from auth.users where email = '<your email>');`

New studios wait with `approval = 'pending'`. The admin signs in to the app and
approves or rejects them there; the manager is notified. Complaints are
answered in the same place.

## Dummy studios

For testing, a studio can have `is_dummy = true`. Booking one takes no money:
`checkout` records a payment with provider `test` and confirms the booking.
Accounts for testing have `"dummy": true` in `raw_app_meta_data` and an address
that ends in `@jamcon.test`; the sign-in screen accepts the part before it as an
ID.

Before real studios join, run `dummy/remove.sql` in the SQL editor. It removes
all of them with their bookings.

## Running the app against it

In `mobile/`:

```
flutter run --dart-define-from-file=config/live.json
```

The file holds the project's address and publishable key. Both are public; never
put a secret key there. It can also hold `GOOGLE_CLIENT_ID` for Google sign-in, and `FIREBASE_API_KEY`,
`FIREBASE_APP_ID`, `FIREBASE_SENDER_ID` and `FIREBASE_PROJECT_ID` for phone
notifications. Without the file the app shows its sample data.

## Tests

- `tests/run.sh` checks the booking and access rules on a throwaway PostgreSQL.
- `deno test --allow-env` in `functions/` checks the bKash calls.
