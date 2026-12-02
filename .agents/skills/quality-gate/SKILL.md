---
name: quality-gate
description: Run the checks that must pass before a task can be reported done. Use at the end of every implementation task.
---

# quality-gate

Run, in order, and record the real output:
1. `dart format --set-exit-if-changed .`
2. `flutter analyze` (no warnings)
3. `flutter test --coverage` (coverage floor from `TECH_STACK.md`)
4. The hard-coded text check and the named critical tests relevant to the task (`TDD_STRATEGY.md` section 7).
5. `git status`: only the files the plan listed changed; no protected file changed without an approved decision; no dependency added.

If any step fails, fix the cause; never weaken a test, lint rule or threshold. Report only what you ran. Integration tests on a device are run before a release candidate, not on every task.
