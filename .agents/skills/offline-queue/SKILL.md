---
name: offline-queue
description: Add or change a queueable action using the outbox. Use when an action must survive loss of signal. Follows OFFLINE_AND_SYNC.md exactly.
---

# offline-queue

1. Check the action is in the queueable table of `OFFLINE_AND_SYNC.md` section 2. Availability, sign-in and SOS are not queued.
2. Write the tests first: enqueue on network failure, payload and key frozen, restart persistence, ordering per job, each outcome row of section 7.
3. Register the action in the sync registry: how to send it, and the pure function that says whether the server state is already at or past the target (superseded).
4. The key is created once at enqueue and reused on every retry. The payload never changes.
5. Show the pending overlay with a "waiting to sync" marker; never claim confirmation before the server answers.
6. Photos are copied to the app-private directory and deleted after a confirmed upload.

`core/sync` is a protected area: changes to the worker itself go through `record-decision`.
