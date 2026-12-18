---
description: "Use when writing or updating RSpec examples under spec/."
applyTo: "spec/**/*_spec.rb"
---
- Use FactoryBot (`create`, `build`, `build_stubbed`) rather than fixtures.
- Use lazy `let` for scenario data shared by an example group, and override it in nested `context` blocks when behavior depends on a different state. Keep one-off values inline when extracting them would obscure the example.
- Prefer `build_stubbed` only for behavior that does not rely on persistence, database queries, callbacks requiring saved records, or association reloads. Use `build` for unsaved model validation and `create` when persistence, scopes, callbacks, or database-backed associations are part of the behavior.
- Avoid eager `let!` unless setup must happen before the example even when the value is not referenced; otherwise prefer lazy `let` to keep setup focused on the exercised behavior.
- Organize examples with `describe` for the method or behavior under test and `context` for meaningful conditions; start context descriptions with "when" or "with" where practical.
- Keep each `it` focused on one behavior and prefer a single primary expectation when practical.
- Test observable behavior. Request specs should exercise routes, authentication, authorization, responses, and persisted outcomes rather than controller internals.
- Put real browser, JavaScript, and Turbo interaction coverage in `test/system/`, which uses the shared Playwright harness.