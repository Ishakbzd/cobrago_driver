---
name: record-decision
description: Record an open question, a conflict between sources, or a proposed change to an approved document in DECISIONS.md, then stop on the affected part. Use whenever a spec is missing, ambiguous or contradictory.
---

# record-decision

1. Add a new row to section 3 of `DECISIONS.md` with the next free Q number: the question in one or two sentences, what it blocks (task numbers), and the source of the gap (file and rule).
2. For a conflict, quote both sources and state what the app will do meanwhile only if the owner has already approved a default; otherwise state nothing.
3. For a proposed change to an APPROVED document, add a P entry describing the change; do not edit the document.
4. Stop work on the blocked part. Continue only on unblocked parts of the task, and say so in `STATUS.md`.

Never answer the question yourself, and never choose an OPEN decision silently.
