---
name: resume-session
description: Start every session safely. Read the repository memory, check the working tree, run the tests, and pick up the first unfinished task only. Use at the start of any session.
---

# resume-session

The repository is the memory. Chat history is not.

1. Read `AGENTS.md`, `STATUS.md`, and the task file named in `STATUS.md`.
2. Run `git status` and `git log -10`. Review any WIP commit and any uncommitted change before touching anything.
3. Run `flutter analyze` and `flutter test`. Record the real results.
4. Find the first task that is not DONE. Do that task only.
5. If the tree is dirty with work you did not start, or tests fail before you change anything, stop and report. Do not fix unrelated failures silently.
6. Before starting the task, write it in `STATUS.md` as IN PROGRESS with the files you expect to touch (write-ahead).

Do not: rely on memory of an earlier session, start a second task, or edit an APPROVED document.
