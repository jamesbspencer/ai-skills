# Third-Party Notices

This repository vendors and adapts skills from the following upstream open-source projects.

## [`mattpocock/skills`](https://github.com/mattpocock/skills)

- **Upstream Repository**: https://github.com/mattpocock/skills
- **Pinned Commit**: `558baad`
- **License**: MIT

### Vendored Skills (Copied Verbatim)

| Local Path | Upstream Path |
|---|---|
| [`skills/test-driven-dev/`](./skills/test-driven-dev/) *(renamed from `tdd`)* | [`skills/engineering/tdd/`](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/tdd) |
| [`skills/diagnosing-bugs/`](./skills/diagnosing-bugs/) | [`skills/engineering/diagnosing-bugs/`](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/diagnosing-bugs) |
| [`skills/codebase-design/`](./skills/codebase-design/) | [`skills/engineering/codebase-design/`](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/codebase-design) |
| [`skills/domain-modeling/`](./skills/domain-modeling/) | [`skills/engineering/domain-modeling/`](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/domain-modeling) |
| [`skills/research/`](./skills/research/) | [`skills/engineering/research/`](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/research) |
| [`skills/prototype/`](./skills/prototype/) | [`skills/engineering/prototype/`](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/prototype) |
| [`skills/setup-wizard/`](./skills/setup-wizard/) *(renamed from `wizard`)* | [`skills/engineering/wizard/`](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/wizard) |
| [`skills/grilling/`](./skills/grilling/) | [`skills/productivity/grilling/`](https://github.com/mattpocock/skills/tree/558baad/skills/productivity/grilling) |
| [`skills/handoff/`](./skills/handoff/) | [`skills/productivity/handoff/`](https://github.com/mattpocock/skills/tree/558baad/skills/productivity/handoff) |
| [`skills/writing-for-agents/`](./skills/writing-for-agents/) | [`skills/productivity/writing-for-agents/`](https://github.com/mattpocock/skills/tree/558baad/skills/productivity/writing-for-agents) |

### Adapted Into Local Skills

| Local Skill | Upstream Source | What Was Adapted |
|---|---|---|
| [`skills/code-review/`](./skills/code-review/) | [`skills/engineering/code-review/`](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/code-review) | Documented repo standards check, Fowler code smell baseline, and optional `Spec Fidelity Reviewer` axis |
| [`skills/cpr/`](./skills/cpr/) | [`skills/engineering/pr/`](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/pr) (originally inspired by Dex Horthy / Humanlayer [`show-me`](https://github.com/humanlayer/skills/blob/main/plugins/show-me/skills/show-me/SKILL.md)) | PR body template (`Summary`, `Evidence`, `Merge Danger`) in Phase 6 |
| [`skills/plan/`](./skills/plan/) | [`grill-with-docs`](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/grill-with-docs), [`grill-me`](https://github.com/mattpocock/skills/tree/558baad/skills/productivity/grill-me), [`to-spec`](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/to-spec), [`to-tickets`](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/to-tickets) | Combined into a single 3-phase `Align → Spec → Tickets` planning workflow (plus interview-only mode) with local/GitHub/Gitea publishing |
| [`skills/repo-audit/`](./skills/repo-audit/) | [`skills/engineering/improve-codebase-architecture/`](https://github.com/mattpocock/skills/tree/558baad/skills/engineering/improve-codebase-architecture) | Architecture Deepening mode (`references/architecture-deepening.md` and `references/HTML-REPORT.md`) merged into `repo-audit` |

### MIT License

```text
MIT License

Copyright (c) 2026 Matt Pocock

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

---

## [`DietrichGebert/ponytail`](https://github.com/DietrichGebert/ponytail)

- **Upstream Repository**: https://github.com/DietrichGebert/ponytail
- **Pinned Commit**: `c018488` (`v5.4.0`)
- **License**: MIT

### Vendored & Renamed Skills

| Local Path | Upstream Path |
|---|---|
| [`skills/minimal-mode/`](./skills/minimal-mode/) *(renamed from `ponytail`)* | [`skills/ponytail/`](https://github.com/DietrichGebert/ponytail/tree/c018488/skills/ponytail) |

### Adapted Into Local Skills

| Local Skill | Upstream Source | What Was Adapted |
|---|---|---|
| [`skills/code-review/`](./skills/code-review/) | [`skills/ponytail-review/`](https://github.com/DietrichGebert/ponytail/tree/c018488/skills/ponytail-review) | Lean/anti-bloat checklist (`delete`, `reuse`, `stdlib/native`, `yagni`, `merge`, `split`), outside-diff caller checks, expected-load assumption, and `shortcut:` comment respect |
| [`skills/repo-audit/`](./skills/repo-audit/) | [`skills/ponytail-audit/`](https://github.com/DietrichGebert/ponytail/tree/c018488/skills/ponytail-audit), [`skills/ponytail-debt/`](https://github.com/DietrichGebert/ponytail/tree/c018488/skills/ponytail-debt) | Standard Audit mode (`SKILL.md`) and Shortcut Debt Ledger mode (`references/shortcut-debt.md`) combined with `improve-codebase-architecture` |

### MIT License

```text
MIT License

Copyright (c) 2026 DietrichGebert

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

---

## [`tt-a1i/archify`](https://github.com/tt-a1i/archify) *(External Reference — Not Vendored)*

- **Upstream Repository**: https://github.com/tt-a1i/archify
- **Pinned Reference**: `e34325a` (`v3.5.0`)
- **License**: Apache License 2.0 (pre-transition MIT contributions remain MIT per upstream `NOTICE` and `LICENSE-MIT`)

[`skills/archify/`](./skills/archify/) is a thin wrapper that locates and delegates to an
externally installed `tt-a1i/archify` checkout (`ARCHIFY_BIN` / `ARCHIFY_HOME` or standard local
paths) rather than vendoring upstream source code into this repository. See the upstream
[`LICENSE`](https://github.com/tt-a1i/archify/blob/e34325a/LICENSE),
[`NOTICE`](https://github.com/tt-a1i/archify/blob/e34325a/NOTICE), and
[`THIRD_PARTY_NOTICES.md`](https://github.com/tt-a1i/archify/blob/e34325a/THIRD_PARTY_NOTICES.md)
for full license terms.
