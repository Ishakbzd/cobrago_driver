---
name: validate-spec
description: Check a specification for completeness, consistency and contradictions with the architecture, API contract map and decisions. Reports findings, never approves. Use in a fresh session before the owner reviews a spec.
---

# validate-spec

Work in a fresh session. Read the spec, then `ARCHITECTURE.md`, `API_CONTRACT_MAP.md`, `ERROR_MAP.md`, `STATE_MACHINES.md`, `DECISIONS.md`.

Check:
- every template section is present and none is a placeholder;
- each rule cites a BR or decision, and no rule is invented;
- routes, fields and status values match the contract map exactly; PENDING_SHAPE routes are not treated as known;
- state transitions match `STATE_MACHINES.md`;
- the dependency rule and the feature dependency map are respected;
- offline behavior matches `OFFLINE_AND_SYNC.md`;
- every failure has a driver-facing outcome in `ERROR_MAP.md`;
- tests are named and in TDD order; acceptance criteria are testable;
- no contradiction with another spec or with the inherited decisions.

Output: a findings list (blocking, should fix, note) with file and line references. Do not edit the spec, do not approve it.
