---
description: "Use when changing Rails controllers or route declarations."
applyTo: "app/controllers/**/*.rb,config/routes.rb"
---
- Use named Rails routes and keep route declarations explicit; keep the organization `/:slug` route last so it does not shadow defined routes.
- Load organization context from the current request into `@organization`; do not store page-navigation context in session or global state.
- Enforce authorization in controller/server-side behavior, not only by hiding links in views.
- Keep controller actions focused on request orchestration and move substantial reusable business operations into models or service objects.
- Before passing collections to a view, inspect the templates and partials they render; eager-load associations those views access with `includes` (or `preload`/`eager_load` when their behavior is specifically needed) to reduce N+1 queries.
- Include nested associations when rendered views traverse them, but avoid speculative or blanket eager loading; keep filtering, ordering, and pagination in the database where practical.
- Put reusable domain behavior in a clearly named model method when multiple actions or callers need it, rather than duplicating business rules across controllers; keep request parsing, redirects, and response rendering in controllers.
- Cover route behavior and access control with request specs.