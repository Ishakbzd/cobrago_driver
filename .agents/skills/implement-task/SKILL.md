---
name: implement-task
description: Implement one approved task with strict test-first development, following the architecture and the task plan. Use only after the plan is approved.
---

# implement-task

Preconditions: task plan approved; specs APPROVED; `STATUS.md` shows the task IN PROGRESS with files listed.

For each behavior in the plan, in layer order (domain, data, bloc, presentation):
1. Write the failing test. Run it. Confirm it fails for the right reason.
2. Write the minimum code to pass. Run it. Confirm it passes.
3. Refactor with tests green.
4. Commit after each file group with a clear message.

Rules: follow the dependency rule in `AGENTS.md`; use `scaffold-feature` and `write-bloc-and-tests` helpers; for routes use `api-contract-sync`; for user text use `add-translations`; for queued actions use `offline-queue`. Do not touch protected files, do not add dependencies, do not edit tests to pass, do not build data layers for PENDING_SHAPE routes. If something is ambiguous or conflicting, stop and use `record-decision`.

For how much code to write, apply `ponytail` at level `full` (subordinate to `AGENTS.md`); for presentation widgets, apply `material-design-3-ui` through `DESIGN_SYSTEM.md`.

Finish with `quality-gate`, update `STATUS.md`, and write the final report with real command output.
