# Repository Standards

## Agent Guidelines

### Code Style
- Use `set -euo pipefail` for shell scripts
- Use pre-increment (`((++VAR))`) rather than post-increment (`((VAR++))`)
- Follow the repository's code conventions and patterns

### Implementation
- Put deterministic, repeatable logic in executable scripts under `scripts/`
- Keep [README.md](../../../README.md), `docs/<name>.md`, `install.sh`, and `tests/test_install.sh` synchronized
- Put each skill in `skills/<name>/SKILL.md` with lowercase hyphenated `name` and a concise third-person trigger `description`
- Keep body ≤ 200 lines and push deep reference into `references/` or `examples/`

### Testing
- All scripts should include proper error handling
- Test edge cases appropriately
- Follow the repository's testing conventions

## Repository Structure
- Repository files should follow the standard AI Skills structure
- Each skill must have a `SKILL.md`; `scripts/`, `references/`, and `examples/` are optional
- `references/` and `examples/` directories should only contain documentation and sample files
