# COBRAGO Driver app: documentation index

| Property | Value |
| --- | --- |
| ID | DRV-INDEX |
| Version | 0.1 |
| Date | November 27, 2026 |
| Owner | Tech Lead |
| Status | DRAFT |

Load only what the task needs. Every file carries a status; only APPROVED files may be implemented. All files start as DRAFT and become APPROVED only by the owner.

## Which document for which task

| Task | Read |
| --- | --- |
| Any session | `../AGENTS.md`, `../STATUS.md`, the task file, then `01_ARCHITECTURE/ARCHITECTURE.md` |
| A business question | `00_PROJECT_DEFINITION/BUSINESS_RULES_DRIVER.md`, then `GLOSSARY.md`, `OVERVIEW.md` |
| A feature | `02_FEATURES/DRV-Fxx_*.md`, `03_API/API_CONTRACT_MAP.md`, `04_STATE_MACHINES/STATE_MACHINES.md` |
| A network, error or auth question | `03_API/API_CONTRACT_MAP.md`, `03_API/ERROR_MAP.md`, `01_ARCHITECTURE/ARCHITECTURE.md` sections 6 and 9 |
| Offline behavior | `01_ARCHITECTURE/OFFLINE_AND_SYNC.md` |
| UI, theme, layout, accessibility | `01_ARCHITECTURE/DESIGN_SYSTEM.md` |
| Writing tests | `01_ARCHITECTURE/TDD_STRATEGY.md` |
| A package choice | `01_ARCHITECTURE/TECH_STACK.md` |
| A decision or open question | `../DECISIONS.md` |
| What comes next | `05_IMPLEMENTATION_PLAN/IMPLEMENTATION_ORDER.md`, `../STATUS.md` |
| Writing a new spec | `_TEMPLATES/Feature_Template.md` |

## Map

```
AGENTS.md  STATUS.md  DECISIONS.md  .agents/skills/
PROJECT_DOCUMENTATION/
  00_INDEX.md
  00_PROJECT_DEFINITION/   OVERVIEW.md, BUSINESS_RULES_DRIVER.md, GLOSSARY.md, SOURCES.md
  01_ARCHITECTURE/         ARCHITECTURE.md, TECH_STACK.md, TDD_STRATEGY.md, OFFLINE_AND_SYNC.md
                           DESIGN_SYSTEM.md
  02_FEATURES/             DRV-F01 ... DRV-F12 (one spec per feature)
  03_API/                  API_CONTRACT_MAP.md, ERROR_MAP.md
  04_STATE_MACHINES/       STATE_MACHINES.md
  05_IMPLEMENTATION_PLAN/  IMPLEMENTATION_ORDER.md
  _TEMPLATES/              Feature_Template.md
```

## Document lifecycle

| Status | Meaning | Agent may implement? |
| --- | --- | --- |
| DRAFT | Being written | No |
| UNDER_REVIEW | Being checked | No |
| APPROVED | Owner approved it | Yes, within approved scope |
| IMPLEMENTED | Code written, verification pending | No new work implied |
| VERIFIED | Acceptance criteria, tests and review passed | Complete |

Changing an APPROVED document needs an impact analysis: dependent features, API contract map, tests, existing code.
