# In

A members-only travel and lifestyle concierge: an iOS app for members, a website for
applications and billing, and a web dashboard for concierges.

| Path            | What                                                                                                           |
| --------------- | -------------------------------------------------------------------------------------------------------------- |
| `apps/ios`      | Member app: Expo SDK 58, Expo Router with native tabs, EAS builds                                              |
| `apps/web`      | Next.js 16: public site, Stripe, concierge dashboard, admin, member API                                        |
| `packages/core` | Shared types (generated from the database), design tokens, ranking and matching                                |
| `supabase`      | Migrations, row-level security, pgTAP tests, demo seed, local config                                           |
| `docs`          | [The plan](docs/plan.md), [the runbook](docs/runbook.md), [iPhone and App Store](docs/iphone-and-app-store.md) |

## Quick start

```bash
pnpm install
```

```bash
pnpm db:start
```

```bash
pnpm db:test
```

```bash
pnpm dev:web
```

Requires Node 22, pnpm 10.28 and Docker. The runbook covers the iPhone development build,
CI and changing the database.

## Principles

- **Privacy first.** Row-level security on every table, tested cell by cell. Members see only
  their own data; concierges see only the members in their care, and only while they are.
  Opening a member's profile is always logged.
- **Nothing payment-related outside Stripe.** We keep IDs, plan, status and renewal date.
- **The app sells nothing.** Applying and paying happen on the website only.
