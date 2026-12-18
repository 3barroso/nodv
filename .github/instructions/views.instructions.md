---
description: "Use when changing Rails ERB templates and layouts."
applyTo: "app/views/**/*.erb"
---
- Use named route helpers rather than hard-coded application paths.
- Use Ruby conditionals around `link_to`; `link_to` does not accept an `if:` option.
- Pass request-specific organization context explicitly to shared partials, following the layout's `@organization` pattern.
- Reuse shared templates or partials when public and admin pages display the same content, and pass their data as locals.
- Preserve semantic HTML and accessible names for interactive controls.
- Use Tailwind utility classes for view-specific layout and small variations; follow existing spacing, color, typography, and responsive utility patterns.
- Keep class attributes readable and consistent: group related utilities by purpose (layout, sizing, spacing, typography, color, borders/effects, then responsive or state variants), and split long class lists across lines when the surrounding ERB remains clear.
- Before adding custom CSS or repeating a long utility combination, check `app/assets/tailwind/application.css` for an existing component class or shared `@apply` pattern.
- Put reusable visual patterns in Tailwind's existing `@layer components` in `app/assets/tailwind/application.css`, using semantic class names and `@apply` for repeated utility combinations; keep one-off styling in the template.
- Prefer shared component styles over copy-pasting the same utility bundle across templates, and prefer Tailwind theme utilities over hard-coded CSS values when an equivalent exists.
- Do not add a competing styling framework or duplicate Tailwind rules in `app/assets/stylesheets/application.css` without a clear need; Tailwind source changes belong in `app/assets/tailwind/application.css`.