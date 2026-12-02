---
name: review-diff
description: Review a finished change against the approved specs in a fresh session, independent of the session that wrote it. Reports findings; does not replace owner approval.
---

# review-diff

Work in a fresh session. Do not trust the implementer's summary.

1. Read the task file, the specs, and the diff (`git diff` against the task's base).
2. Check against the specs and acceptance criteria, one by one.
3. Check the dependency rule, feature boundaries, protected files, and that no dependency was added.
4. Check tests: written first (commit order), meaningful, none edited or skipped to pass; run the suite and read the output.
5. Check the contract: no guessed fields, nothing built for PENDING_SHAPE routes, fixtures match the contract map.
6. Check behavior rules: no accept, decline or claim controls; only the legal next step; idempotency key created once and reused; no hard-coded text; money in cents; no secrets or personal data in logs.
7. Check offline and error handling against `OFFLINE_AND_SYNC.md` and `ERROR_MAP.md`.

8. Optional lean, bug and risk pass with `ponytail-review` (and `ponytail-audit` for a whole feature). Its findings are advisory and never replace the spec checks above. For UI changes, also check `DESIGN_SYSTEM.md` and the `material-design-3-ui` review contract.

Output: findings (blocking, should fix, note) with file and line. Do not fix code. The owner reviews the final diff.
