---
name: scaffold-feature
description: Create the empty clean-architecture folder skeleton and test mirror for a feature from its approved spec. Use at the start of a feature task.
---

# scaffold-feature

1. Confirm the feature spec is APPROVED and the feature folder name matches `ARCHITECTURE.md` section 5.
2. Create `lib/features/<feature>/` with `data/{datasources,models,repositories}`, `domain/{entities,repositories,usecases}`, `presentation/{bloc,pages,widgets}`, creating only the folders the spec needs.
3. Create the mirrored `test/features/<feature>/` folders and `test/fixtures/` entries for approved routes.
4. Create no production classes: classes come from failing tests, one at a time.
5. Register nothing in `core/di` until a use case exists.

Do not create folders for layers the feature does not need, and never import another feature's data or presentation code.
