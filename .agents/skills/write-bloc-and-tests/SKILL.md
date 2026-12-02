---
name: write-bloc-and-tests
description: Write a Bloc with its events and states test-first using bloc_test. Use for any screen-flow state.
---

# write-bloc-and-tests

1. List events and states from the feature spec. Events and states are sealed classes with value equality.
2. For each event, write a `bloc_test` first: given fake use cases, the exact state sequence expected, including in-flight, success, each failure and the offline or pending overlay.
3. Submit-style events use a droppable handler; write the double-tap test first (T-IDEM-02).
4. Make it pass with the minimum code. The Bloc calls use cases only. No `BuildContext`, no navigation, no snackbar, no other Bloc.
5. Failure states carry a domain `Failure`, never a string.
6. Add the widget test for each state a driver can see.

Do not put business rules in a Bloc: they belong in use cases or entities.
