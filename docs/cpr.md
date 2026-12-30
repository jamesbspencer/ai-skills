# `cpr`

> **Skill definition:** [`skills/cpr/SKILL.md`](../skills/cpr/SKILL.md)  
> **Supporting files:** [`references/conventional-commits.md`](../skills/cpr/references/conventional-commits.md), [`references/pii-remediation.md`](../skills/cpr/references/pii-remediation.md), [`references/pr-workflow.md`](../skills/cpr/references/pr-workflow.md), [`scripts/check-pii.sh`](../skills/cpr/scripts/check-pii.sh)  
> **Origin:** Custom skill with PR template adapted from [`mattpocock/skills`](https://github.com/mattpocock/skills) (MIT, `558baad`; originally inspired by Dex Horthy / Humanlayer [`show-me`](https://github.com/humanlayer/skills/blob/main/plugins/show-me/skills/show-me/SKILL.md))

---

## What does it do?

`cpr` (**Commit, Push, and PR**) is an end-to-end release hygiene workflow that takes uncommitted workspace changes all the way through auditing, documentation synchronization, committing, pushing, and opening or updating a Pull Request on GitHub (`gh`) or Gitea (`gt`).

It executes six structured phases:

1. **Inspect Changes & PII Audit:** Runs `git status` and the bundled [`check-pii.sh`](../skills/cpr/scripts/check-pii.sh) scanner, plus a manual diff check for credentials, tokens, private keys, personal identifiers, public WAN IPs, personal domains, and sensitive config files.
2. **Remediation (with Hard Halt Rule):** Parameterizes fixable leaks (`${VAR_NAME}`), creates `.example` templates, and updates `.gitignore`. If a leak cannot be safely auto-remediated, it **halts immediately** without committing or pushing and alerts the user with redacted details.
3. **Documentation Sync:** Checks every changed file against repository documentation (`README.md`, `docs/`, routing tables, auth guides, automation runbooks) and updates anything stale, keeping Mermaid diagrams and relative links valid.
4. **Selective Staging & Conventional Commit:** Stages explicit files (never a blind `git add .`) and creates a structured Conventional Commit (`<type>(<scope>): <summary>` with rationale, bullets, docs updated, and verification run).
5. **Push & Verify:** Checks branch/remote, pushes (setting upstream if needed), and verifies a clean working tree with `git status`.
6. **Create or Update PR:** On non-default branches, auto-detects GitHub (`gh`) or Gitea (`gt`, via [`gitea`](./gitea.md)) and opens or updates a PR using a concise visual template: **Summary** (diagram/tree/diff-sketch), **Evidence** (before/after), and **Merge Danger** (`one-way`/`two-way` door and blast radius).

---

## How is it useful?

- **Prevents accidental secret leaks:** Running `check-pii.sh` plus a manual diff inspection catches keys, tokens, personal domains, and unignored `.env` files *before* they ever enter git history.
- **Keeps documentation permanently synchronized:** Forces a deliberate check of READMEs, docs, and diagrams on every commit so documentation never drifts silently.
- **Produces high-signal commits and PRs:** Conventional commits give clean history, and the `Summary` / `Evidence` / `Merge Danger` PR template lets reviewers grasp impact and rollback risk in seconds.
- **Works seamlessly on both GitHub and Gitea:** Uses `gh` or `gt` interchangeably based on `git remote -v`, including fallback handling for common CLI quirks (like `gh pr edit` GraphQL errors).

---

## When to use it?

Use `cpr` whenever you are ready to:

- Commit local changes cleanly with a pre-commit PII/secrets audit.
- Push a completed feature or fix branch to GitHub or Gitea.
- Open or update a Pull Request with structured summary, test evidence, and blast-radius notes.
- Make sure documentation updates are bundled alongside code or config changes.

---

## Usage Scenario

**Situation:** You added a new skill `skills/my-tool/` and updated `README.md`, `install.sh`, and `tests/test_install.sh` on branch `feat/my-tool` hosted on a self-hosted Gitea instance.

1. You tell the agent: *"Use cpr to commit, push, and open a PR."*
2. **Phase 1 & 2:** The agent runs `git status` and `./skills/cpr/scripts/check-pii.sh`. Suppose it catches a hardcoded personal domain in an example snippet—it replaces it with `example.com` and re-verifies clean output.
3. **Phase 3:** It checks that `README.md` catalog, `install.sh` usage examples, and `tests/test_install.sh` are all aligned with the new skill.
4. **Phase 4:** It stages the exact files and commits using `feat(skills): add my-tool skill and tests` with a clear body describing what changed and the test output.
5. **Phase 5:** It pushes `feat/my-tool` to `origin` with `-u`.
6. **Phase 6:** It detects Gitea from `git remote -v`, checks for an existing PR via `gt pr view`, and runs `gt pr create --body-file -` with the **Summary** file tree, **Evidence** (`./tests/run_tests.sh` output), and **Merge Danger** (`two-way`, `isolated`). It returns the commit SHA, clean PII status, and clickable PR URL.
