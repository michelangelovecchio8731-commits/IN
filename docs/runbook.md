# Runbook

How to run, test and change In. Commands are run from the repository root unless a step
says otherwise.

## What you need

- **Node 22**: `node --version` should print `v22.x`.
- **pnpm 10.28**: `npm install -g pnpm@10.28.0`
- **Docker** running (Docker Desktop, or OrbStack on a Mac). The local Supabase stack runs in it.
- **For the iPhone**: see [iphone-and-app-store.md](iphone-and-app-store.md). No Mac or
  Xcode needed; Expo builds the app in its cloud.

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

## iPhone

**Start with TestFlight:** follow [iphone-and-app-store.md](iphone-and-app-store.md). It works
from a Windows PC with only a browser, and after a one-time setup each milestone reaches your
phone by itself (I push a tag such as `ios-m4`; Expo builds it and sends it to TestFlight).

**Development build (optional, later):** for live editing on a computer. The phone loads code
from a development server on that computer, so changes appear on save. It needs the TestFlight
setup above first (Expo project and Apple account). From `apps/ios`:

1. Register your iPhone, then open the link on the phone and install the profile:

   ```bash
   eas device:create
   ```

2. Build the development app in Expo's cloud (10 to 20 minutes), then install **In (Dev)** from
   the link it prints. If iOS asks for Developer Mode: Settings → Privacy & Security →
   Developer Mode → On, then restart the phone.

   ```bash
   eas build --profile development --platform ios
   ```

3. From the repository root, start the development server and open **In (Dev)** on the phone
   (same Wi-Fi as the computer):

   ```bash
   pnpm dev:ios
   ```

   If your network blocks that, use a tunnel:

   ```bash
   pnpm --filter @in/ios start --tunnel
   ```

Rebuild only when native things change (a new native module, fonts, the icon, or
`app.config.ts`); TypeScript changes reload on save.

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
