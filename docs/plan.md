# In: MVP plan

The plan approved before milestone 1, kept here as the living spec. Changes made while
building are listed first; everything below them is the plan as agreed.

## Changes since approval

Made during milestone 1, each for a concrete reason:

- **Reference data lives in migrations, not the seed.** The 8 launch cities, the tag
  vocabulary, the membership tier and its two prices, algorithm weights and settings are
  needed in production too. `supabase/seed.sql` holds demo content only (venues, people,
  trips, requests) and never runs in production.
- **"In scope" for a concierge, precisely:** assigned to one of the member's trips (until
  30 days after it ends), or the member has a current trip, or one starting within 14
  days, in the concierge's city, or an open request is assigned to them. Conversations a
  concierge handled stay visible for 30 days after they close. (The plan said "upcoming";
  14 days keeps far-off trips private.)
- **The private parts of a profile are readable only through audited functions.** Taste,
  never-book-me and private notes have no direct staff read access at all; staff see them
  through `get_member_360` (full profile) or `get_member_brief` (request sidebar), and both
  write the audit row. So "a profile can't be read without being logged" holds even for
  someone calling the API directly. Denied attempts are logged too.
- **Lapsed or suspended members** can sign in and read their history, but the database
  refuses new requests, trips and messages from them.
- **Two-factor for staff is a database setting** (`staff_mfa_required`), on by default. The
  local seed turns it off so you can use the dashboard without an authenticator app.
- **Supabase CLI 3** uses `supabase/config.jsonc` (it replaced `config.toml`).

## 1. Decisions

- The approval email links to a private `/join/<token>` page (valid 14 days) that opens a
  fresh Stripe Checkout session, because Checkout links expire within 24 hours and the
  member chooses monthly or six-monthly.
- Every conversation is a request. The concierge card's Message button opens the trip's
  standing conversation; specific asks are their own requests. Routing: the trip's City
  Concierge; with no trip, in a guides-only city or outside our cities, the Lifestyle
  Manager.
- Staff-only data never sits in a member-readable table (RLS is per row, not per column).
  Members write only through insert policies and narrow functions.
- Opening a member profile and writing the audit row happen in one database call.
- Staff sign in with an email code plus an authenticator app, enforced in RLS (aal2).
- App Review gets a fixed code for one allowlisted email (server-side, rate-limited, logged).
- Taste keeps stated and learned weights separately. Questions live in `packages/core`;
  answers in the database.
- Ranking and matching run on the server, so they can be retuned without an app release.
  Each assignment stores every candidate's features.
- Discreet by default: lock-screen notifications without content, blurred app switcher,
  no account enumeration, no location access.

## 2. Monorepo

```
apps/ios          Expo SDK 58, Expo Router (native tabs), EAS
apps/web          Next.js 16, Tailwind 4: site, Stripe, dashboard, member API, cron routes
packages/core     generated DB types, design tokens; ranking, matching, taste, time (M2)
supabase          migrations, pgTAP tests, seed, config
docs              this plan, the runbook
```

- The app reads and writes through Supabase with RLS. Privileged actions (create trip +
  matching, ranked Explore, ratings, account deletion, the review code) go through
  `/api/app/*` with the member's token.
- Dashboard actions run as the signed-in staff member, so RLS applies there too. The
  service key is used only by webhooks, cron and matching/learning writes.
- Scheduled jobs: Supabase `pg_cron` calls protected routes every 5 minutes.

## 3. Database

See `supabase/migrations/` (each file starts with what it covers). Conventions: uuid keys,
`created_at`/`updated_at`, RLS on every table (default deny), moments in UTC with the
place's IANA timezone, trip days as local dates, display always in city time.

### Who sees what (enforced by RLS, tested in `supabase/tests/`)

| Data                                                       | Member                    | City Concierge                                | Lifestyle Manager      | Admin                           |
| ---------------------------------------------------------- | ------------------------- | --------------------------------------------- | ---------------------- | ------------------------------- |
| Profile, trips, bookings                                   | Own                       | Members in scope (trips only in their cities) | Portfolio              | All                             |
| Taste, never-book-me, private notes                        | Own (notes: never)        | Audited functions only                        | Audited functions only | Audited functions only          |
| Requests and messages                                      | Own, minus internal notes | Their city for members in scope, or assigned  | Portfolio              | All                             |
| Booking internals                                          | —                         | Their city, members in scope                  | Portfolio              | All                             |
| Match breakdowns, change requests, concierge ratings       | Own submissions only      | Own average only                              | Portfolio              | All                             |
| Published venues, cities, tags, photos                     | Read                      | Read; edit own cities                         | Read, edit             | All                             |
| Partners, agreements, contacts, insiders                   | —                         | Own cities                                    | All                    | All                             |
| Applications, invites, tiers and prices, weights, settings | —                         | —                                             | Weights: read          | All                             |
| Audit log                                                  | —                         | —                                             | —                      | Read (append-only for everyone) |

Retention: declined applications deleted after 90 days (milestone 8 job); share links stop
working a week after the trip; deleting an account removes personal data and keeps ratings
anonymised.

## 4. Ranking and matching (`packages/core`, milestone 2)

Matching (weights in `algorithm_configs`): specialty 0.35 (cosine similarity of taste and
specialties), language 0.20, load 0.15, availability 0.10, rating 0.10 (Bayesian), history
0.10. Excluded: no availability, at capacity (unless nobody else), or a concierge the member
rated 2 or below or asked to move away from. Behind a `MatchScorer` interface so a trained
model can replace it.

Ranking: taste 0.45, quality 0.20, price fit 0.15, access 0.10, freshness 0.10. Hard filters:
never-book-me, out of season, unpublished. A "why we picked this" line from the strongest
contributors.

Learning: after a rating, each venue tag's learned weight moves by
0.08 × (score − 3) / 2 × tag weight (clamped); venue and concierge averages are recomputed
(already done in the database).

Request states: new → in progress → options sent → confirmed → completed, with "couldn't
fulfil" from any open state and member cancellation until completion.

## 5. Screens

iOS: sign in (email code), Face ID, privacy blur, onboarding (10 questions), inactive state;
Home, Explore, Requests, Trips, Profile tabs as described in the approved plan.

Website: `/`, `/apply`, `/i/<code>`, `/apply/thanks`, `/join/<token>`, `/welcome`, `/account`,
`/t/<token>`, `/privacy`, `/terms`, `/support`.

Dashboard: sign in (email code + authenticator), queue with SLA, request workspace, members
and Member 360, trips and matching, directory with CSV import, templates, admin.

## 6. Milestones

1. **Foundations and database** (done): monorepo, tooling, CI, migrations, RLS, functions,
   storage, pgTAP tests, seed, generated types, placeholder web and iOS apps, EAS config.
2. **Core logic**: taste questions and vectors, ranking and why lines, matching, learning,
   request states, SLA, city-time helpers, with unit tests.
3. **Join flow (web)**: landing, apply, staff sign-in with MFA, application review,
   approval email, join page, Stripe Checkout, webhooks, activation, welcome email,
   account page with Customer Portal, complimentary memberships, price sync.
4. **Member app foundation**: design system, sign-in, review code, Face ID, privacy blur,
   onboarding, Profile, inactive state, delete account.
5. **Explore and directory**: ranking API, Explore, venue detail, saves, ask to book;
   dashboard directory, partners, agreements, contacts, CSV import.
6. **Trips and matching**: add trip, matching with stored breakdown, concierge
   introduction, Home, offline itinerary, share link, change of concierge; dashboard
   trips, breakdown, override.
7. **Requests and the concierge dashboard**: requests, live chat, options, confirmations,
   Add to Calendar; queue with SLA, request workspace, templates, Member 360; push.
8. **Close the loop and launch prep**: reminders, auto-complete, ratings and learning,
   remaining admin, polish, App Store prep, TestFlight.

## 7. Dependencies

Approved with the plan: Expo SDK modules, TanStack Query (+ AsyncStorage persister), zod,
date-fns + @date-fns/tz, stripe, resend + @react-email/components, papaparse, shadcn/ui
(Radix, lucide-react, clsx, tailwind-merge, cva), vitest, eslint, prettier, Supabase CLI
(pgTAP), Playwright. Added in milestone 1 only what's listed in each `package.json`.

## 8. Designed for later

Android (Expo), Wallet card (member number + status), Live Activities and widgets (bookings
carry UTC time, timezone, address), Sign in with Apple (accounts keyed by user ID), partner
payouts (commission and guarantee use recorded per booking), live inventory (agreements),
AI (scorer interfaces with stored features).
