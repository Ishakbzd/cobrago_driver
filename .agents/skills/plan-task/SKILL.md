---
name: plan-task
description: Produce a read-only implementation plan and task file for one approved task. Use before implement-task. Makes no code changes and waits for owner approval.
---

# plan-task

1. Confirm the specs for the task are APPROVED. If any is DRAFT or UNDER_REVIEW, stop and report.
2. Read the specs, the contract map rows involved, the error map, and the existing code with `git` and file listing.
3. Write the task file: stories and acceptance criteria covered; the exact tests to write first, per layer, in order; the files to create or change; protected files that must not change; contract shape status for each route (what can be built, what waits); risks; the commands that prove done.
4. List any open question that blocks part of the task, and split the task so the unblocked part can proceed.
5. Make no code changes. Wait for the owner's approval of the plan.

Output: the task file and a short summary. This mode never edits code.
