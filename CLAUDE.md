# AI Job Application Assistant

Helps a user save job postings, keep a base resume/skills profile, and track
applications (with AI-tailored resumes and cover notes, to be built).

## Stack

- **Next.js 15** (pinned `15.5.x`), App Router, React 19, TypeScript (strict)
- **Tailwind CSS v4** (CSS-first config in `src/app/globals.css`, no `tailwind.config`)
- **shadcn/ui** (style `radix-nova`, base color `neutral`, Radix primitives, lucide icons)
- **Supabase** via `@supabase/ssr` + `@supabase/supabase-js` (Postgres, Auth, RLS)
- **zod** for input validation
- ESLint 9 (flat config, `next/core-web-vitals` + `next/typescript`)

## Commands

```bash
npm run dev     # local dev server
npm run build   # production build (must pass)
npm run lint    # eslint (must pass)
```

## Folder structure

Uses the `src/` directory. Import alias `@/*` -> `src/*`.

```
src/
  app/                    # App Router routes
    layout.tsx            # root layout: app shell (sidebar + header)
    page.tsx              # Dashboard (/)
    jobs/page.tsx         # Jobs (/jobs)
    profile/page.tsx      # Profile (/profile)
    globals.css           # Tailwind v4 + shadcn theme tokens
  components/
    app-sidebar.tsx       # sidebar nav, highlights the active route
    ui/                   # shadcn/ui generated components (edit sparingly)
  hooks/                  # client hooks (shadcn's use-mobile)
  lib/
    env.server.ts         # zod-validated server-only env (AI_API_KEY)
    utils.ts              # cn() helper
    supabase/
      env.ts              # public Supabase URL/anon key lookup
      client.ts           # browser client (Client Components)
      server.ts           # cookie-based server client (RSC, actions, routes)
      middleware.ts       # updateSession(): refreshes the auth session
  middleware.ts           # runs updateSession on every non-static request
supabase/
  schema.sql              # tables, enum, indexes, RLS policies (idempotent)
```

Put feature code next to its route (e.g. `src/app/jobs/actions.ts`,
`src/app/jobs/_components/`). Shared code goes in `src/components` / `src/lib`.

## Coding rules

1. **Server Actions for mutations.** All writes (create/update/delete) go
   through Server Actions (`"use server"`) using the server Supabase client
   from `@/lib/supabase/server`. Don't add API routes for mutations unless
   something external must call them (e.g. webhooks).
2. **Validate every input with zod.** Parse form data, action arguments,
   route params, search params and any external/AI responses with a zod schema
   before use. Never trust client input; derive `user_id` from
   `supabase.auth.getUser()` on the server, never from the request body.
3. **No secrets in code.** All config comes from env vars; never hard-code
   keys, URLs or tokens. `.env*` files are gitignored except `.env.example`.
4. **AI_API_KEY is server-only.** Read it only via `getServerEnv()` in
   `src/lib/env.server.ts` (guarded by `import "server-only"`). Never prefix it
   with `NEXT_PUBLIC_`, never pass it to or import it from a Client Component,
   and never return it from a Server Action. All AI calls run on the server.
5. **RLS is the source of truth for access control.** Every table has RLS
   enabled with owner-only policies (`auth.uid() = user_id`). Use the anon key
   with the user's session; do not introduce a service-role key in app code.
6. Schema changes go in `supabase/schema.sql` and must stay idempotent.

## Environment variables

See `.env.example`. Copy it to `.env.local`.

| Name                            | Exposure      | Used by                                   |
| ------------------------------- | ------------- | ----------------------------------------- |
| `NEXT_PUBLIC_SUPABASE_URL`      | public        | browser + server Supabase clients, middleware |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | public        | browser + server Supabase clients, middleware |
| `AI_API_KEY`                    | server-only   | server-side AI calls via `getServerEnv()` |

`NEXT_PUBLIC_*` values are inlined into the client bundle at build time, so
they must be present when running `next build` for deployment. Reference them
as literal `process.env.NEXT_PUBLIC_...` expressions (no dynamic lookup) so
Next.js can inline them. The anon key is public by design; RLS protects data.
