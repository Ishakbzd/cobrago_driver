---
name: api-contract-sync
description: Compare a route with the approved shape in the API contract map before writing its model or data source. Use whenever code touches an API route.
---

# api-contract-sync

1. Find the route in `03_API/API_CONTRACT_MAP.md` and read its shape status.
2. APPROVED_SHAPE: add or update the JSON fixture first, then the model parse test, then the model and data source.
3. PARTIAL: build only what the contract defines (the request side and the fields listed). Do not model undefined response fields.
4. PENDING_SHAPE: build domain, use case and Bloc against a fake repository only. Write no model and no data source. Add or update the question in `DECISIONS.md` and stop on that part.
5. If the live route table, OpenAPI and a component spec disagree, record the conflict with `record-decision`. Never choose.
6. When the owner approves a shape, update the contract map first, then follow step 2.

Never guess field names, enums or required fields.
