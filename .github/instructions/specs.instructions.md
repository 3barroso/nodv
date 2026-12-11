---
description: "Use when writing or updating RSpec examples under spec/."
applyTo: "spec/**/*_spec.rb"
---
- Use FactoryBot (`create`, `build`, `build_stubbed`) rather than fixtures.
- Prefer `build_stubbed` for unit examples that do not need database persistence; use `create` when persistence or database behavior is under test.
- Organize examples with `describe` and `context`; start context descriptions with "when" or "with" where practical.
- Keep each `it` focused on one behavior and prefer a single primary expectation when practical.
- Test observable behavior. Request specs should exercise routes, authentication, authorization, responses, and persisted outcomes rather than controller internals.
- Put real browser, JavaScript, and Turbo interaction coverage in `test/system/`, which uses the shared Playwright harness.