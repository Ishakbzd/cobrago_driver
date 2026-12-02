---
name: add-translations
description: Add user-facing text through ARB files and localization keys. Use whenever a widget, error message or label needs text. English only for this app, but all text is in ARB.
---

# add-translations

1. Never write user-visible text in Dart. Add a key to the English ARB file with a clear name and a description line for translators.
2. Error text comes from the keys in `03_API/ERROR_MAP.md`. Add a key there first if a new failure needs one.
3. Use placeholders for values; never concatenate translated fragments.
4. Regenerate localization output; never edit generated files.
5. Never show the backend `message`. Never use a translated string as a status value.
6. Run the hard-coded text check (T-L10N-01).

Money and dates are formatted at the widget edge with the locale and the America/Iqaluit zone.
