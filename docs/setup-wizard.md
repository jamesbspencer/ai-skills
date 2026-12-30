# `setup-wizard`

> **Skill definition:** [`skills/setup-wizard/SKILL.md`](../skills/setup-wizard/SKILL.md)  
> **Supporting files:** [`template.sh`](../skills/setup-wizard/template.sh)  
> **Origin:** Curated from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`, renamed from `wizard`)

---

## What does it do?

`setup-wizard` generates an **interactive bash wizard** (built on [`template.sh`](../skills/setup-wizard/template.sh)) that walks a human step by step through manual procedures only a human can perform—such as creating API keys, clicking through third-party dashboards, configuring CI secrets, or running one-off migrations/cutovers.

The bundled `template.sh` library already handles the UX:
- Stage-by-stage progress counter and clean screen per stage
- Cross-platform URL opening (Linux, macOS, WSL)
- Hidden secret entry (`ask_secret`)
- Idempotent `.env` upserts (`write_env`)
- GitHub CI secret/variable writes (`set_secret`, `set_var`)
- Explicit confirmation gates (`confirm`, `pause`) and a closing summary

The skill follows four steps:

1. **Scope the procedure:** Scans `.env*`, `README`, `docker-compose*`, framework config, and `.github/workflows/*` (catching every `secrets.*` / `vars.*` reference) first—never asks cold—then confirms the ordered stage list, value origins, destinations, and secret/public classification with you.
2. **Map each stage's journey:** Writes exact click-by-click instructions (e.g., *"Dashboard → Developers → API keys → Reveal test key → copy"*) without inventing UI paths it doesn't know.
3. **Author the wizard:** Copies `template.sh`, keeps the library above the `STAGES` marker untouched, adds one focused `stage` per step, sets `TOTAL_STAGES`, opens each URL before asking for its value, uses `ask_secret` for secrets, and puts `confirm` before irreversible actions.
4. **Verify and hand off:** Runs `bash -n` (and `shellcheck` if installed), `chmod +x`, statically traces every captured value and CI secret name against the workflow files (never runs it end-to-end since it blocks on human input), and explains how to run it.

Wizards are ephemeral by default (delete when done), or committed and linked from `README.md` for repeatable onboarding.

---

## How is it useful?

- **Eliminates tedious manual checklists:** Turns *"open 6 dashboards, copy 9 keys, paste into `.env` and GitHub Secrets without typos"* into a guided, calm, one-command script.
- **Reduces secret leaks and errors:** Hidden input avoids echoing keys into terminals, idempotent `.env` upserts prevent duplicate lines, and static verification guarantees every `set_secret` matches `.github/workflows/*.yml` exactly.
- **Consistent, polished UX:** Reusing `template.sh` guarantees every generated wizard behaves identically and reliably across Linux, macOS, and WSL.

---

## When to use it?

Use `setup-wizard` when:

- Provisioning new cloud infrastructure, OAuth apps, webhooks, or third-party integrations.
- Bootstrapping `.env` files and GitHub Actions secrets/variables for a fresh environment.
- Guiding a human safely through a one-off production migration or DNS/service cutover.

*Do not invoke `setup-wizard` for steps the agent can perform automatically itself.*

---

## Usage Scenario

**Situation:** You're deploying a new Next.js app that needs Stripe keys, a Resend API key, a Postgres URL, and 4 matching GitHub Actions secrets before CI can deploy.

1. You ask: *"Create a setup wizard for provisioning our staging environment and CI secrets."*
2. The agent scans `.env.example`, `docker-compose.yml`, and `.github/workflows/deploy.yml`, finding every required env var and `secrets.*` reference.
3. It presents a 4-stage plan (Postgres → Stripe → Resend → Verify & Summary) showing where each value comes from, where it writes (`.env`, `gh secret`, or both), and which inputs are secret.
4. After you confirm, it generates `scripts/setup-staging.sh` from `template.sh`, validates syntax with `bash -n` + `shellcheck`, marks it executable, and verifies every secret name matches `deploy.yml`.
5. You run `./scripts/setup-staging.sh`, follow the auto-opened URLs stage by stage, paste values securely, and finish with a populated `.env` and configured GitHub secrets.
