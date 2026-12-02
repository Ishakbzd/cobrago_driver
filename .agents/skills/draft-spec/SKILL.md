---
name: draft-spec
description: Draft a feature, component or architecture specification from approved sources. Use when a spec is missing or a task needs one. Never approves a document.
---

# draft-spec

1. Read the sources named in `PROJECT_DOCUMENTATION/00_PROJECT_DEFINITION/SOURCES.md` and the existing docs that touch the topic.
2. Copy `_TEMPLATES/Feature_Template.md`. Fill every section. Mark anything not supported by an approved source as OPEN QUESTION and add it to `DECISIONS.md` (use `record-decision`).
3. Link every business rule to its BR or decision number. Do not invent rules, fields, routes or screens.
4. Write acceptance criteria as Given, When, Then, and name the tests in TDD order.
5. Check the route shape status in `03_API/API_CONTRACT_MAP.md`; never describe a PENDING_SHAPE response as if it were known.
6. Set the status to DRAFT. Only the owner changes it.

Output: the new or updated DRAFT file and the list of new open questions.
