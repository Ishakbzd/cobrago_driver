# Third-party skills (vendored, unmodified)

These skills were copied as they are from public repositories. They are advisory (see `AGENTS.md`) and are never edited here. To update one, the owner approves a decision, the new commit is copied over the old one, and this file is updated.

| Skill folder | Source | License | Commit copied | Date copied |
| --- | --- | --- | --- | --- |
| `material-design-3-ui/` (`SKILL.md`, `references/`) | https://github.com/skydashnet/material-design-3-ui-skill | MIT, see `material-design-3-ui/LICENSE` | `82783f76de4a5b08a60421cae935cf8de7ca1ee8` (skill version 1.1.1) | November 29, 2026 |
| `ponytail/`, `ponytail-review/`, `ponytail-audit/`, `ponytail-debt/` (each `SKILL.md`) | https://github.com/DietrichGebert/ponytail | MIT, see `ponytail/LICENSE` | `ebd8654c2c627f721eb8f9c0d1bd4090a29f9e10` | November 29, 2026 |

Not copied from the ponytail repository: `ponytail-gain` and `ponytail-help` (marketing and Claude Code plugin help), the plugin and hook files, the installers, and the Claude Code "band". Nothing from either repository is run: no installer, no hook, no script.

## How they are used here

- `ponytail` shapes how much code an implementation task writes. Level `full` only, never `ultra` (the implementer does not question approved specs). The layers required by `ARCHITECTURE.md` are not "extra abstraction". Its "one small test" is a minimum: the test-first rules in `TDD_STRATEGY.md` still apply in full.
- `ponytail-review` and `ponytail-audit` give an optional lean, bug and risk pass during `review-diff`. Their findings are advisory and never replace the spec checks. `ponytail-debt` collects `shortcut:` comments; any shortcut that departs from an approved spec is not allowed and goes to `DECISIONS.md` instead.
- `material-design-3-ui` guides presentation work, mapped to Flutter by `PROJECT_DOCUMENTATION/01_ARCHITECTURE/DESIGN_SYSTEM.md`. Where the two differ, `DESIGN_SYSTEM.md` and the official Material 3 guidance win.
