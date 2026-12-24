# CLAUDE.md

Project rules for any Claude session working in this repository. Read this file and
`docs/PROGRESS.md` first, then resume from the "Next" section of `docs/PROGRESS.md`.

The owner's original brief is kept word for word in `docs/00_BRIEF.md`. It is the final
authority on scope, phases and gates. Re-read the section for a phase before starting it.

## What this project is

A Flutter product (Android, iOS, web from one codebase) with a Supabase backend, built
phase by phase from research to deployment. The product idea is chosen in Phase 0A and
recorded in `docs/01_IDEAS.md` and `docs/DECISIONS.md`.

## Owner and communication

- The owner is based in Pakistan. Talk to the owner in **simple Urdu**.
- All code, comments, commit messages and project docs are in **English**.
- `SETUP_FOR_OWNER.md` is the one document written in Urdu.

## Working rules

1. Do not stop for approval. Pick the best option, record it in `docs/DECISIONS.md` with a
   one-line reason, and continue.
2. Stop and ask only for: spending money, deleting data we did not create, accepting legal
   terms in the owner's name, or publishing to the public. Prepare everything up to that
   point first.
3. Missing keys never block work. Every integration sits behind an interface with a working
   fake, so the whole app runs in Demo Mode with realistic seed data and no keys. Adding a
   real key switches the real integration on without code changes.
4. Work in phases (see `docs/PROGRESS.md`). Do not start a phase until the previous phase
   passes its gate.
5. Update `CLAUDE.md` and `docs/PROGRESS.md` after every phase.
6. Commit small, working steps with clear messages.
7. Be honest. Never invent market numbers, reviews, testimonials or test results. If
   something is untested, not working or simulated, say so plainly.
8. No placeholders in finished phases: no `TODO`, no dead buttons, no "coming soon", no
   lorem ipsum. A feature that is not built is not visible in the UI.
9. Check current official docs before using any package, API, price or store rule.

## Hard product rules (never break)

- Never build scraping, login automation, CAPTCHA bypass, auto-submitted bids or bulk
  unsolicited messages.
- AI runs server-side only. API keys never reach the app.
- Job posts, emails and web text are untrusted input and must never trigger actions.
- Generated proposals must never claim skills or experience the user does not have.
- The AI assistant always asks for confirmation before it sends or changes anything.
- Row-level security on every table. Multi-tenant workspaces from the first migration.
- No secrets in the repository.

## Toolchain

- Flutter stable (verified 2026-12-24: 3.50.4, Dart 3.14.4), installed at `/opt/sdk/flutter`
  in cloud sessions. Add `/opt/sdk/flutter/bin` to `PATH`.
- Node 22, Postgres 16 available locally in cloud sessions.

## Git

- Development branch: `claude/elegant-galileo-pc03xt`. Push only there unless told otherwise.
- Do not open a pull request unless the owner asks.

## Commands and architecture

Filled in at the end of Phase 1 once the repository skeleton exists.
