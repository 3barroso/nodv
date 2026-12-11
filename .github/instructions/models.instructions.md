---
description: "Use when changing Active Record models in app/models."
applyTo: "app/models/**/*.rb"
---
- Keep associations, validations, and scopes near the top of each model, grouped consistently.
- Use explicit hash mappings for enums rather than positional arrays.
- Prefer callbacks for local normalization or lifecycle invariants only. Use explicit service or job calls for new cross-model side effects.
- Make association ownership and deletion behavior explicit with appropriate `dependent:` options.
- Keep scopes composable and return relations; add ordering only when it is part of the scope's documented behavior.