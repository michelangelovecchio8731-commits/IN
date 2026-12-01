# Runbook

How to run, test and change In. Commands are run from the repository root unless a step
says otherwise.

## What you need

- **Node 22**: `node --version` should print `v22.x`.
- **pnpm 10.28**: `npm install -g pnpm@10.28.0`
- **Docker** running (Docker Desktop, or OrbStack on a Mac). The local Supabase stack runs in it.
- **For the iPhone** (only from the "iPhone" section on): a paid Apple Developer Program
  membership, an Expo account, and `npm install -g eas-cli`. No Mac or Xcode needed: EAS
  builds the app in Expo's cloud.

## First run

```bash
pnpm install
```

```bash
pnpm db:start
```

The first start downloads the Supabase images (a few minutes), then applies every migration
and the demo data. It prints the local URLs and keys.

```bash
pnpm db:test
```

Runs the 208 database tests: every cell of the access table, routing, response targets,
two-factor enforcement, share links, ratings and account deletion. Expect `All tests successful`.

```bash
pnpm test
```

Unit tests for `packages/core` (types and design-token contrast checks).

```bash
pnpm dev:web
```

The placeholder site at http://localhost:3000.

### Local tools

- **Supabase Studio** (browse tables, run SQL): http://127.0.0.1:54323
- **Mailpit** (every email the local stack sends, including sign-in codes): http://127.0.0.1:54324
- **Reset the database** to fresh demo data at any time: `pnpm db:reset`

### Demo accounts

All fictional. Locally, sign-in codes arrive in Mailpit.

| Email                                           | Who                                                                                                                                          |
| ----------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- |
| admin@in.example                                | Admin                                                                                                                                        |
| eleanor@team.in.example                         | Lifestyle Manager: Max, James, Celeste, Alex                                                                                                 |
| matteo@team.in.example                          | Lifestyle Manager: Hélène, Leila                                                                                                             |
| camille@team.in.example, julien@team.in.example | City Concierges, Paris (each city has one or two: giulia, luca, chiara, nicolo, ines, oliver, priya, lucia, daniel, sophie @team.in.example) |
| max@members.in.example                          | Techno night owl, in London tonight                                                                                                          |
| helene@members.in.example                       | Gallery-going architect, Venice next week                                                                                                    |
| james@members.in.example                        | Family who dine early, Rome in twelve days                                                                                                   |
| leila@members.in.example                        | Wellness-first founder, in Paris now                                                                                                         |
| celeste@members.in.example                      | Fashion-week regular, Milan in two days                                                                                                      |
| review@in.example                               | App Review account: in Paris now, not yet onboarded                                                                                          |

### See the privacy rules for yourself

Paste either snippet into Studio's SQL editor and run it. Each acts as one person for that
query only, reads data and changes nothing. Studio shows the result of the last line.

As Max, a member: he sees only himself.

```sql
select set_config('role', 'authenticated', true);
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-b000-000000000001","role":"authenticated"}', true);
select full_name, email from profiles;
```

As Camille, City Concierge in Paris: only the members in her care right now (Leila and Alex),
and no direct access to private notes.

```sql
select set_config('role', 'authenticated', true);
select set_config('request.jwt.claims', '{"sub":"00000000-0000-4000-a000-000000000105","role":"authenticated","aal":"aal2"}', true);
select full_name, (select count(*) from member_notes) as private_notes_she_can_read
from profiles where kind = 'member';
```

## iPhone: development build

You do this once. After that, code changes reach your phone instantly.

1. Log in to Expo:

   ```bash
   eas login
   ```

2. Open `apps/ios/app.config.ts` and set `BASE_BUNDLE_ID` to your own reverse-domain ID,
   e.g. `club.yourdomain.in`. Apple ties the app to it, so change it before the first build.

3. Create the EAS project, from `apps/ios`:

   ```bash
   cd apps/ios
   ```

   ```bash
   eas init
   ```

   It prints a project ID. Paste it into `EAS_PROJECT_ID` at the top of `app.config.ts`.

4. Register your iPhone:

   ```bash
   eas device:create
   ```

   Choose the website option, open the link on your iPhone, and install the profile
   (Settings → Profile Downloaded → Install).

5. Build the development app in Expo's cloud (10 to 20 minutes):

   ```bash
   eas build --profile development --platform ios
   ```

   The first time, let EAS sign in to your Apple account and create the certificate and
   provisioning profile. When the build finishes, open the link it prints on your iPhone
   and install **In (Dev)**. If iOS asks for Developer Mode: Settings → Privacy & Security →
   Developer Mode → On, then restart the phone.

6. Start the development server, back at the repository root:

   ```bash
   cd ../..
   ```

   ```bash
   pnpm dev:ios
   ```

   With your phone on the same Wi-Fi as your computer, open **In (Dev)** and pick the server,
   or scan the QR code in the terminal with the Camera. If your network blocks that, start
   with a tunnel instead:

   ```bash
   pnpm --filter @in/ios start --tunnel
   ```

**What you should see:** a dark splash with "In"; five native tabs (Home, Explore, Requests,
Trips, Profile) with SF Symbols that turn brass when selected; large serif titles that
shrink into a translucent header as you scroll; and on iOS 26, the Liquid Glass tab bar that
tucks away as you scroll down. Each tab says which milestone fills it.

**Rebuild only when native things change:** a new native module, fonts, the icon, or
`app.config.ts`. Anything in TypeScript reloads on save.

## Continuous integration

Every push to GitHub runs `.github/workflows/ci.yml`:

- **Format, lint, types, tests, web build** (all packages).
- **Database**: starts Supabase, applies migrations and the seed, runs the pgTAP tests, and
  fails if `packages/core/src/db/database.types.ts` is out of date.

## Changing the database

1. Create a migration:

   ```bash
   pnpm exec supabase migration new describe_the_change
   ```

2. Write the SQL in the new file under `supabase/migrations/`. Every new table needs
   `enable row level security` and policies, and a test in `supabase/tests/`.
3. Apply it, test it, and regenerate the types:

   ```bash
   pnpm db:reset
   ```

   ```bash
   pnpm db:test
   ```

   ```bash
   pnpm db:types
   ```

Never edit a migration that has already run on a shared database; add a new one instead.

## Troubleshooting

- **`pnpm db:start` fails straight away**: Docker isn't running, or ports 54321 to 54324 are
  in use (`pnpm db:stop` stops an old stack).
- **The phone can't find the development server**: check both are on the same Wi-Fi, or use
  the tunnel command above.
- **"Untrusted Developer" or "Developer Mode required" on the phone**: see step 5.
- **Types out of date in CI**: run `pnpm db:reset` then `pnpm db:types` and commit the result.
