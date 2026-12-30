# AGENTS.md

Repository guidance for AI coding agents working in `ai-skills`.

## Verification

Run before committing changes:

```bash
./tests/run_tests.sh                  # Full suite
./skills/cpr/scripts/check-pii.sh     # PII and secrets audit
```

Parameterize tokens, credentials, private keys, personal domains, and public IPs with `${VAR_NAME}` or `example.com`.

<important if="you are adding, renaming, removing, or editing a skill">
- Put each skill in `skills/<name>/SKILL.md` with lowercase hyphenated `name` and a concise third-person trigger `description` (one trigger per distinct branch; keep body ≤ 200 lines and push deep reference into `references/` or `examples/`).
- Put deterministic, repeatable logic in executable scripts under `scripts/`.
- Keep [README.md](./README.md), `docs/<name>.md`, `install.sh`, and `tests/test_install.sh` synchronized when adding, renaming, or removing a skill.
- Upstream vendored sets (`mattpocock/skills` @ `558baad`, `DietrichGebert/ponytail` @ `c018488`) and external notices are tracked in [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md).
</important>

<important if="you are writing or modifying bash scripts">
- Under `set -euo pipefail`, use pre-increment (`((++VAR))`) rather than post-increment (`((VAR++))`); incrementing from `0` with post-increment exits `1`.
</important>

<important if="you are working with Gitea or the gitea skill">
- Target `gt` (`gitea-cli` v2.x), not legacy `tea`. See [skills/gitea/SKILL.md](./skills/gitea/SKILL.md) and check `gt <cmd> --help` for exact flags.
</important>

<important if="you are installing skills, editing install.sh, or working with archify">
- `archify` is opt-in (excluded from bare `./install.sh`; pass `archify` or `--with-archify`) and delegates to an external `tt-a1i/archify` (`v3.5.0`, Node >= 18) checkout; Explainer default is `offer`. See [skills/archify/SKILL.md](./skills/archify/SKILL.md).
</important>
